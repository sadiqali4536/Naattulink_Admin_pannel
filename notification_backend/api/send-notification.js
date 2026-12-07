const admin = require('firebase-admin');

// Initialize Firebase Admin with environment variables in Vercel
if (!admin.apps.length) {
  try {
    let credential;
    if (process.env.FIREBASE_ADMIN_KEY_BASE64) {
      const serviceAccount = JSON.parse(
        Buffer.from(process.env.FIREBASE_ADMIN_KEY_BASE64, 'base64').toString('utf8')
      );
      credential = admin.credential.cert(serviceAccount);
    } else if (process.env.FIREBASE_PROJECT_ID && process.env.FIREBASE_CLIENT_EMAIL && process.env.FIREBASE_PRIVATE_KEY) {
      credential = admin.credential.cert({
        projectId: process.env.FIREBASE_PROJECT_ID,
        clientEmail: process.env.FIREBASE_CLIENT_EMAIL,
        privateKey: process.env.FIREBASE_PRIVATE_KEY.replace(/\\n/g, '\n'),
      });
    } else {
      credential = admin.credential.applicationDefault();
    }
    admin.initializeApp({ credential });
  } catch (error) {
    console.error("Firebase admin initialization error:", error.message);
  }
}

module.exports = async function handler(req, res) {
  // CORS configuration (allow requests from Flutter Web)
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'OPTIONS, POST');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');

  if (req.method === 'OPTIONS') {
    return res.status(200).end();
  }

  if (req.method !== 'POST') {
    return res.status(405).json({ success: false, message: 'Method Not Allowed' });
  }

  const { notificationId } = req.body || {};
  if (!notificationId) {
    return res.status(400).json({ success: false, message: 'Missing notificationId' });
  }

  // Verify Firebase ID Token
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ success: false, message: 'Unauthorized: Missing token' });
  }
  const idToken = authHeader.split('Bearer ')[1];

  let decodedToken;
  try {
    decodedToken = await admin.auth().verifyIdToken(idToken);
  } catch (error) {
    return res.status(401).json({ success: false, message: 'Invalid token' });
  }

  const db = admin.firestore();

  try {
    const notifRef = db.collection('notifications').doc(notificationId);
    const notifDoc = await notifRef.get();

    if (!notifDoc.exists) {
      return res.status(404).json({ success: false, message: 'Notification not found' });
    }

    const data = notifDoc.data();
    if (data.status !== 'pending') {
      return res.status(400).json({ success: false, message: 'Notification already processed' });
    }

    // Set to processing
    await notifRef.update({ status: 'processing' });

    // Find recipients
    let collectionsToQuery = [];
    const audience = data.audience;
    if (audience === 'all_users') collectionsToQuery = ['users'];
    else if (audience === 'all_workers') collectionsToQuery = ['workers'];
    else if (audience === 'all_drivers') collectionsToQuery = ['transports'];
    else if (audience === 'all') collectionsToQuery = ['users', 'workers', 'transports'];

    const tokenSet = new Set();
    for (const coll of collectionsToQuery) {
      const snap = await db.collection(coll).get();
      snap.forEach((doc) => {
        const docData = doc.data();

        // Legacy token format
        if (typeof docData.fcmToken === 'string' && docData.fcmToken.trim()) {
          tokenSet.add(docData.fcmToken.trim());
        }

        // Current multi-device format
        if (docData.devices && typeof docData.devices === 'object') {
          for (const [installationId, device] of Object.entries(docData.devices)) {
            if (
              device &&
              typeof device.fcmToken === 'string' &&
              device.fcmToken.trim()
            ) {
              tokenSet.add(device.fcmToken.trim());
            }
          }
        }
      });
    }

    const tokens = [...tokenSet];

    if (tokens.length === 0) {
      await notifRef.update({
        status: 'failed',
        totalRecipients: 0,
        successCount: 0,
        failureCount: 0,
        error: 'No valid FCM tokens found for the selected audience.',
        sentAt: admin.firestore.FieldValue.serverTimestamp()
      });
      return res.status(400).json({ success: false, message: 'No valid FCM tokens found for the selected audience.' });
    }

    let successCount = 0;
    let failureCount = 0;

    const message = {
      notification: {
        title: data.title || '',
        body: data.message || '',
      }
    };

    if (typeof data.deep_link === 'string' && data.deep_link.trim().length > 0) {
      message.data = { deepLink: data.deep_link.trim() };
    }

    if (typeof data.image_url === 'string' && (data.image_url.trim().startsWith('http://') || data.image_url.trim().startsWith('https://'))) {
      const validUrl = encodeURI(data.image_url.trim());
      message.notification.imageUrl = validUrl;
      message.data = message.data || {};
      message.data.imageUrl = validUrl;
      message.android = {
        notification: {
          imageUrl: validUrl
        }
      };
      message.apns = {
        payload: {
          aps: {
            'mutable-content': 1
          }
        },
        fcmOptions: {
          image: validUrl
        }
      };
    }

    // Send in batches of 500
    for (let i = 0; i < tokens.length; i += 500) {
      const chunk = tokens.slice(i, i + 500);
      const chunkMessage = { ...message, tokens: chunk };

      console.log("FCM Payload being sent:", JSON.stringify(chunkMessage, null, 2));
      const response = await admin.messaging().sendEachForMulticast(chunkMessage);
      successCount += response.successCount;
      failureCount += response.failureCount;

      if (response.failureCount > 0) {
        response.responses.forEach((resp, idx) => {
          if (!resp.success) {
            console.error(`Failed to send to token ${chunk[idx]}:`, resp.error);
          }
        });
      }
    }

    let finalStatus = 'sent';
    if (successCount === 0 && failureCount > 0) finalStatus = 'failed';
    else if (failureCount > 0) finalStatus = 'partial';

    // Update notification status and 48-hour expiry from successful send time
    const nowMs = Date.now();
    const expiresAt = admin.firestore.Timestamp.fromMillis(nowMs + 48 * 60 * 60 * 1000);
    await notifRef.update({
      status: finalStatus,
      totalRecipients: tokens.length,
      successCount,
      failureCount,
      sentAt: admin.firestore.FieldValue.serverTimestamp(),
      sent_at: admin.firestore.FieldValue.serverTimestamp(),
      expires_at: expiresAt,
      cleanup_status: 'pending',
    });

    return res.status(200).json({ success: true, message: 'Notification sent', finalStatus });
  } catch (error) {
    console.error("Error processing notification:", error);

    try {
      await db.collection('notifications').doc(notificationId).update({
        status: 'failed',
        error: error.message
      });
    } catch (e) { }

    return res.status(500).json({ success: false, message: 'Internal Server Error', error: error.message });
  }
};

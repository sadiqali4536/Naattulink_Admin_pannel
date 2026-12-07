const admin = require('firebase-admin');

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
    console.error('Firebase admin initialization error:', error.message);
  }
}

async function isImageSharedElsewhere(db, currentNotifId, imageUrl, imageFileId) {
  if (!imageUrl && !imageFileId) return false;

  // 1. Check other notifications
  if (imageUrl) {
    const otherNotifs = await db
      .collection('notifications')
      .where('image_url', '==', imageUrl)
      .limit(2)
      .get();
    for (const doc of otherNotifs.docs) {
      if (doc.id !== currentNotifId) return true;
    }
  }

  // 2. Check shared collections (banners, services, offers, products, store_products)
  const collectionsToCheck = [
    { name: 'banners', fields: ['image', 'imageUrl', 'image_url'] },
    { name: 'services', fields: ['image', 'imageUrl', 'image_url'] },
    { name: 'offers', fields: ['image', 'imageUrl', 'image_url'] },
    { name: 'products', fields: ['image', 'imageUrl', 'image_url'] },
    { name: 'store_products', fields: ['image', 'imageUrl', 'image_url'] },
  ];

  for (const col of collectionsToCheck) {
    if (!imageUrl) continue;
    for (const field of col.fields) {
      const snap = await db
        .collection(col.name)
        .where(field, '==', imageUrl)
        .limit(1)
        .get();
      if (!snap.empty) return true;
    }
  }

  return false;
}

async function deleteFromImageKit(fileId) {
  const privateKey = process.env.IMAGEKIT_PRIVATE_KEY;
  if (!privateKey) {
    throw new Error('IMAGEKIT_PRIVATE_KEY is not configured');
  }
  const authHeader = 'Basic ' + Buffer.from(`${privateKey}:`).toString('base64');
  const response = await fetch(`https://api.imagekit.io/v1/files/${encodeURIComponent(fileId)}`, {
    method: 'DELETE',
    headers: {
      Authorization: authHeader,
    },
  });

  // 204 No Content or 200 OK = deleted; 404 = already deleted
  if (response.status === 204 || response.status === 200 || response.status === 404) {
    return true;
  }

  const bodyText = await response.text().catch(() => '');
  throw new Error(`ImageKit DELETE failed (${response.status}): ${bodyText}`);
}

module.exports = async function handler(req, res) {
  if (req.method !== 'GET' && req.method !== 'POST') {
    return res.status(405).json({ success: false, message: 'Method Not Allowed' });
  }

  const cronSecret = process.env.CRON_SECRET;
  if (cronSecret) {
    const authHeader = req.headers.authorization || '';
    if (authHeader !== `Bearer ${cronSecret}`) {
      return res.status(401).json({ success: false, message: 'Unauthorized' });
    }
  }

  const db = admin.firestore();
  const now = admin.firestore.Timestamp.now();

  let processed = 0;
  let deletedNotifications = 0;
  let deletedImages = 0;
  let preservedSharedImages = 0;
  let failedRetries = 0;

  try {
    const expiredSnap = await db
      .collection('notifications')
      .where('expires_at', '<=', now)
      .limit(50)
      .get();

    for (const doc of expiredSnap.docs) {
      processed++;
      const data = doc.data() || {};
      const imageUrl = (data.image_url || '').toString().trim();
      const imageFileId = (data.image_file_id || '').toString().trim();

      try {
        if (imageFileId) {
          const isShared = await isImageSharedElsewhere(db, doc.id, imageUrl, imageFileId);
          if (isShared) {
            preservedSharedImages++;
          } else {
            await deleteFromImageKit(imageFileId);
            deletedImages++;
          }
        }

        await doc.ref.delete();
        deletedNotifications++;
      } catch (err) {
        failedRetries++;
        console.error(`Cleanup failed for notification ${doc.id}:`, err.message);
        await doc.ref.update({
          cleanup_status: 'retry',
          cleanup_error: err.message,
          cleanup_retry_count: admin.firestore.FieldValue.increment(1),
          cleanup_last_attempt: admin.firestore.FieldValue.serverTimestamp(),
        });
      }
    }

    return res.status(200).json({
      success: true,
      processed,
      deletedNotifications,
      deletedImages,
      preservedSharedImages,
      failedRetries,
    });
  } catch (error) {
    console.error('Cleanup cron error:', error);
    return res.status(500).json({ success: false, error: error.message });
  }
};

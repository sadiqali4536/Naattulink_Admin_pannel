const { admin, db } = require('../imagekit/firebaseAdmin');
const ImageKit = require('imagekit');

module.exports = async function handler(req, res) {
  if (req.method !== 'GET' && req.method !== 'POST') {
    return res.status(405).json({ success: false, message: 'Method Not Allowed' });
  }

  try {
    const now = admin.firestore.Timestamp.now();
    const expiredSnap = await db
      .collection('notifications')
      .where('expires_at', '<=', now)
      .limit(50)
      .get();

    if (expiredSnap.empty) {
      return res.status(200).json({
        success: true,
        processed: 0,
        deletedDocs: 0,
        deletedImages: 0,
        failed: 0,
      });
    }

    let deletedDocs = 0;
    let deletedImages = 0;
    let failed = 0;

    // Lazy-init ImageKit client using banners provider if needed
    let imagekitClient = null;
    async function getImageKitClient() {
      if (imagekitClient) return imagekitClient;
      const provSnap = await db
        .collection('imagekit_providers')
        .where('storageType', '==', 'banners')
        .limit(1)
        .get();
      if (!provSnap.empty) {
        const prov = provSnap.docs[0].data();
        const secretName = prov.secretName || 'IMAGEKIT_PRIVATE_KEY_BANNERS_1';
        const privateKey = process.env[secretName];
        if (privateKey && prov.publicKey && prov.urlEndpoint) {
          imagekitClient = new ImageKit({
            publicKey: prov.publicKey,
            privateKey,
            urlEndpoint: prov.urlEndpoint,
          });
        }
      }
      return imagekitClient;
    }

    for (const doc of expiredSnap.docs) {
      const data = doc.data() || {};
      const fileId = (data.image_file_id || '').toString().trim();
      const isOwnedExclusively = data.image_owned_by_notification === true;

      try {
        if (fileId && isOwnedExclusively) {
          const ik = await getImageKitClient();
          if (!ik) {
            throw new Error('ImageKit client not configured for cleanup');
          }
          try {
            await ik.deleteFile(fileId);
            deletedImages++;
          } catch (ikErr) {
            const msg = (ikErr && ikErr.message ? ikErr.message : '').toLowerCase();
            // If file already deleted from ImageKit, proceed to delete Firestore doc
            if (!msg.includes('not found') && !msg.includes('does not exist')) {
              throw ikErr;
            }
          }
        }

        await doc.ref.delete();
        deletedDocs++;
      } catch (err) {
        failed++;
        console.error(`Cleanup failed for notification ${doc.id}:`, err.message);
      }
    }

    return res.status(200).json({
      success: true,
      processed: expiredSnap.size,
      deletedDocs,
      deletedImages,
      failed,
    });
  } catch (error) {
    console.error('Notification cleanup cron error:', error);
    return res.status(500).json({
      success: false,
      message: 'Cleanup failed',
      error: error.message,
    });
  }
};

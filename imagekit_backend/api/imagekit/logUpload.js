const { admin, db } = require('./firebaseAdmin');

module.exports = async (req, res) => {
  try {
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');
    res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');

    if (req.method === 'OPTIONS') {
      return res.status(200).end();
    }

    if (req.method !== 'POST') {
      return res.status(405).json({ error: 'Method Not Allowed' });
    }

    const { providerId, fileId } = req.body;

    if (!providerId || !fileId) {
      return res.status(400).json({ error: 'providerId and fileId are required' });
    }

    const logRef = db.collection('imagekit_upload_logs').doc(fileId);
    const providerRef = db.collection('imagekit_providers').doc(providerId);

    const result = await db.runTransaction(async (transaction) => {
      const logDoc = await transaction.get(logRef);
      if (logDoc.exists) {
        // Idempotency: Do not increment again
        return { status: 'already_recorded', message: 'Upload was already logged previously' };
      }

      const providerDoc = await transaction.get(providerRef);
      if (!providerDoc.exists) {
        throw new Error('Provider not found');
      }

      const data = providerDoc.data();
      const currentUsage = Number(data.usedThisMonth ?? 0);

      // Create an idempotent log document
      transaction.set(logRef, {
        providerId,
        fileId,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
      });

      // Increment usage manually using current read state to maintain transaction atomic consistency
      transaction.update(providerRef, {
        usedThisMonth: currentUsage + 1
      });

      return { status: 'recorded', newUsage: currentUsage + 1 };
    });

    console.log(`[ImageKit LogUpload] Successfully processed ${fileId} for ${providerId}: ${result.status}`);
    return res.status(200).json(result);
  } catch (error) {
    console.error('[ImageKit LogUpload] Error:', error);
    return res.status(500).json({ error: error.message || 'Internal Server Error' });
  }
};

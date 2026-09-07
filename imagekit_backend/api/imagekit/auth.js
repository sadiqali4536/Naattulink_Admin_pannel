const { admin, db } = require('./firebaseAdmin'); // Assuming firebaseAdmin exports these
const ImageKit = require('imagekit');

module.exports = async (req, res) => {
  try {
    // 1. CORS Headers
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Methods', 'GET, OPTIONS');
    res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');

    if (req.method === 'OPTIONS') {
      return res.status(200).end();
    }

    if (req.method !== 'GET') {
      return res.status(405).json({ error: 'Method Not Allowed' });
    }

    const { storageType } = req.query;

    if (!storageType) {
      return res.status(400).json({ error: 'storageType query parameter is required' });
    }

    // 2. Fetch providers from Firestore
    const snapshot = await db.collection('imagekit_providers')
      .where('storageType', '==', storageType)
      .where('enabled', '==', true)
      .orderBy('priority', 'asc')
      .get();

    if (snapshot.empty) {
      return res.status(404).json({ error: `No enabled ImageKit provider found for ${storageType}` });
    }

    let selectedProvider = null;
    let privateKey = null;

    // 3. Fallback logic: iterate through providers in priority order
    for (const doc of snapshot.docs) {
      const provider = { id: doc.id, ...doc.data() };
      
      const pKey = process.env[provider.secretName];
      if (pKey) {
        selectedProvider = provider;
        privateKey = pKey;
        break; // Found a healthy provider
      } else {
        console.warn(`[ImageKit Auth] Missing environment variable ${provider.secretName} for provider ${provider.id}. Falling back to next priority.`);
      }
    }

    if (!selectedProvider) {
      return res.status(500).json({ error: `No configured ImageKit credentials for ${storageType} (environment variables missing)` });
    }

    // 4. Generate Auth Params
    const imagekit = new ImageKit({
      publicKey: selectedProvider.publicKey,
      privateKey: privateKey,
      urlEndpoint: selectedProvider.urlEndpoint,
    });

    const authParams = imagekit.getAuthenticationParameters();

    // 5. Return Auth payload including providerId and defaultFolder
    return res.status(200).json({
      token: authParams.token,
      expire: authParams.expire,
      signature: authParams.signature,
      publicKey: selectedProvider.publicKey,
      providerId: selectedProvider.id,
      urlEndpoint: selectedProvider.urlEndpoint,
      defaultFolder: selectedProvider.defaultFolder,
    });
  } catch (error) {
    console.error('[ImageKit Auth] Error:', error);
    return res.status(500).json({ error: 'Internal Server Error' });
  }
};

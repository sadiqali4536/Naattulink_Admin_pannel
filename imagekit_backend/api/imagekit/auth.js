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
    console.log(`[ImageKit Auth] Requested storageType: ${storageType}`);

    // Fetch all providers matching the storageType
    const snapshot = await db.collection('imagekit_providers')
      .where('storageType', '==', storageType)
      .get();

    console.log(`[ImageKit Auth] Providers found: ${snapshot.size}`);

    if (snapshot.empty) {
      return res.status(404).json({ error: `No ImageKit provider found for ${storageType}` });
    }

    let selectedProvider = null;
    let privateKey = null;

    // STEP 4 - Sort by priority ASC
    const providers = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
    providers.sort((a, b) => {
      const priorityA = Number(a.priority ?? 999);
      const priorityB = Number(b.priority ?? 999);
      return priorityA - priorityB;
    });

    // Evaluate each provider in priority order
    for (const provider of providers) {
      console.log(`[ImageKit Auth] Evaluating provider: ${provider.id}`);

      // STEP 2 - Check provider health
      console.log(`[ImageKit Auth] -> status: ${provider.status}`);
      if (provider.status && provider.status !== 'HEALTHY') {
        console.log(`[ImageKit Auth] -> SKIPPED: status is not HEALTHY`);
        continue;
      }

      // STEP 3 - Check enabled
      console.log(`[ImageKit Auth] -> enabled: ${provider.enabled}`);
      if (provider.enabled === false) {
        console.log(`[ImageKit Auth] -> SKIPPED: provider is disabled`);
        continue;
      }

      console.log(`[ImageKit Auth] -> priority: ${provider.priority}`);

      // STEP 5 - Check monthly capacity
      const limit = Number(provider.monthlyLimit ?? 0);
      const usage = Number(provider.usedThisMonth ?? 0);
      console.log(`[ImageKit Auth] -> limit: ${limit}, usage: ${usage}`);

      if (usage >= limit) {
        console.log(`[ImageKit Auth] -> SKIPPED: monthly limit reached`);
        continue;
      }

      // STEP 6 - Check credentials
      // Allow fallback to Firestore if env variable is not set
      const pKey = process.env[provider.secretName] || provider.privateKey;
      if (pKey) {
        console.log(`[ImageKit Auth] -> credentials: available`);
      } else {
        console.log(`[ImageKit Auth] -> credentials: missing`);
        console.log(`[ImageKit Auth] -> SKIPPED: credentials missing`);
        continue;
      }

      // STEP 7 - Select FIRST valid provider
      console.log(`[ImageKit Auth] -> SELECTED: ${provider.id}`);
      selectedProvider = provider;
      privateKey = pKey;
      break;
    }

    if (!selectedProvider) {
      return res.status(500).json({ error: `No valid configured ImageKit credentials for ${storageType}` });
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

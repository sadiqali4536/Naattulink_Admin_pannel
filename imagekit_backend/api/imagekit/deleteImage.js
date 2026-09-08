const { db } = require('./firebaseAdmin');

module.exports = async function handler(req, res) {
  // Enable CORS
  res.setHeader('Access-Control-Allow-Credentials', true);
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET,OPTIONS,PATCH,DELETE,POST,PUT');
  res.setHeader('Access-Control-Allow-Headers', 'X-CSRF-Token, X-Requested-With, Accept, Accept-Version, Content-Length, Content-MD5, Content-Type, Date, X-Api-Version, Authorization');

  if (req.method === 'OPTIONS') {
    res.status(200).end();
    return;
  }

  const { fileId, providerId } = req.body;
  if (!fileId || !providerId) {
    return res.status(400).json({ error: "Missing parameters. Required: fileId, providerId" });
  }

  try {
    // 1. Fetch provider details from Firestore to find the secretName
    const doc = await db.collection('imagekit_providers').doc(providerId).get();

    if (!doc.exists) {
      throw new Error(`Provider ${providerId} not found in Firestore`);
    }

    const providerData = doc.data();
    const secretName = providerData.secretName;

    if (!secretName) {
      throw new Error(`Provider ${providerId} is missing secretName configuration`);
    }

    // 2. Look up the private key from Firestore or environment variables
    const privateKey = providerData.privateKey || process.env[secretName];
    if (!privateKey) {
      throw new Error(`Missing private key (both from Firestore and environment variable ${secretName}) for provider ${providerId}`);
    }

    // 3. Convert private key to Basic Auth format (privateKey + ":")
    const authString = Buffer.from(privateKey + ':').toString('base64');

    // 4. Make the exact request specified in the ImageKit Docs
    const response = await fetch(`https://api.imagekit.io/v1/files/${fileId}`, {
      method: 'DELETE',
      headers: {
        'Accept': 'application/json',
        'Authorization': `Basic ${authString}`
      }
    });

    if (!response.ok) {
      const errorText = await response.text();
      throw new Error(`ImageKit API Error (${response.status}): ${errorText}`);
    }

    res.status(200).json({ success: true, message: "Image deleted successfully" });
  } catch (error) {
    console.error("[ImageKit Delete Error]", error);
    res.status(500).json({ error: error.message });
  }
}

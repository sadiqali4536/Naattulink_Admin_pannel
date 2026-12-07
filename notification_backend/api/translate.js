const admin = require('firebase-admin');
const axios = require('axios');

// Initialize Firebase Admin with environment variables or fallback to firebaseAdmin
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
    console.error("Firebase admin initialization error in translate:", error.message);
  }
}

// In-memory cache for translations: key = `${sourceLang}_${targetLang}_${text}`
const translationCache = new Map();

/**
 * Translate single text using Google Translation API with fallback and caching
 */
async function translateText(text, targetLang, sourceLang = 'en') {
  if (!text || typeof text !== 'string' || !text.trim()) {
    return '';
  }

  const trimmed = text.trim();
  const cacheKey = `${sourceLang}_${targetLang}_${trimmed}`;

  if (translationCache.has(cacheKey)) {
    return translationCache.get(cacheKey);
  }

  // If source and target are same, return as is
  if (sourceLang.toLowerCase() === targetLang.toLowerCase()) {
    return trimmed;
  }

  try {
    const url = `https://translate.googleapis.com/translate_a/single?client=gtx&sl=${encodeURIComponent(sourceLang)}&tl=${encodeURIComponent(targetLang)}&dt=t&q=${encodeURIComponent(trimmed)}`;
    const response = await axios.get(url, { timeout: 10000 });
    
    // Result is array of sentence chunks: [[["chunk1", ...], ["chunk2", ...]], ...]
    if (response.data && Array.isArray(response.data[0])) {
      const translatedParts = response.data[0]
        .map(item => (item && item[0] ? item[0] : ''))
        .join('');
      
      const finalResult = translatedParts || trimmed;
      translationCache.set(cacheKey, finalResult);
      return finalResult;
    }
    return trimmed;
  } catch (err) {
    console.error(`Translation error for "${trimmed.substring(0, 30)}..." to ${targetLang}:`, err.message);
    throw err;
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

  // Security: Verify Firebase ID Token if provided or if Firebase initialized
  const authHeader = req.headers.authorization;
  if (authHeader && authHeader.startsWith('Bearer ')) {
    const idToken = authHeader.split('Bearer ')[1];
    try {
      if (admin.apps.length) {
        await admin.auth().verifyIdToken(idToken);
      }
    } catch (err) {
      return res.status(401).json({ success: false, message: 'Unauthorized: Invalid ID token' });
    }
  }

  // Extract payload - supports both:
  // 1) { fields: { name: '...', description: '...' }, targetLanguages: ['en','ml','hi'], sourceLanguage: 'en' }
  // 2) { text: '...', targetLanguages: ['ml','hi'], sourceLanguage: 'en' }
  let { fields, text, targetLanguages = ['en', 'ml', 'hi'], sourceLanguage = 'en' } = req.body || {};

  if (!fields && text) {
    fields = { text: text };
  }

  if (!fields || typeof fields !== 'object') {
    return res.status(400).json({ success: false, message: 'Invalid payload: fields object or text required' });
  }

  try {
    const results = {};

    for (const lang of targetLanguages) {
      results[lang] = {};
    }

    // Process all field translations in parallel per language
    const translationPromises = [];

    for (const [key, value] of Object.entries(fields)) {
      if (typeof value !== 'string') continue;

      for (const targetLang of targetLanguages) {
        if (targetLang.toLowerCase() === sourceLanguage.toLowerCase()) {
          results[targetLang][key] = value;
        } else {
          translationPromises.push(
            translateText(value, targetLang, sourceLanguage)
              .then(translated => {
                results[targetLang][key] = translated;
              })
              .catch(err => {
                // Keep original value on individual failure fallback
                results[targetLang][key] = value;
                console.warn(`Failed translating field ${key} to ${targetLang}: ${err.message}`);
              })
          );
        }
      }
    }

    await Promise.all(translationPromises);

    // If request had single text property, return flat translation map as well for compatibility
    if (text) {
      const flatTranslations = {};
      for (const lang of targetLanguages) {
        flatTranslations[lang] = results[lang]?.text || text;
      }
      return res.status(200).json({
        success: true,
        translations: flatTranslations,
        fields: results,
        status: 'completed',
      });
    }

    return res.status(200).json({
      success: true,
      translations: results,
      status: 'completed',
    });
  } catch (error) {
    console.error('Translation service error:', error);
    return res.status(500).json({
      success: false,
      message: 'Translation failed',
      error: error.message,
    });
  }
};

const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const ImageKit = require("imagekit");
const admin = require("firebase-admin");

admin.initializeApp();

const configs = {
  banners: {
    publicKey: "public_lCHQ34M0MLPZC10qeJYNCM8rQv0=",
    privateKey: "private_KgiMaSuYgh1Xx4Q8ZBOydkQdFx0=",
    urlEndpoint: "https://ik.imagekit.io/naattulink",
  },
  services: {
    publicKey: "public_tllKZT9Hfbe4KFXz9S9T5HYWvzU=",
    privateKey: "private_5R9DaVHXj9Ysxuf41h1BaOV4xe0=",
    urlEndpoint: "https://ik.imagekit.io/mgk8josdiz",
  },
  products: {
    publicKey: "account3_public_key",
    privateKey: "account3_private_key",
    urlEndpoint: "https://ik.imagekit.io/account3",
  },
  workers: {
    publicKey: "account4_public_key",
    privateKey: "account4_private_key",
    urlEndpoint: "https://ik.imagekit.io/account4",
  }
};

function getImageKit(storageType) {
  const config = configs[storageType];

  if (!config) {
    throw new Error(`Unknown storage type: ${storageType}`);
  }

  return new ImageKit(config);
}

exports.deleteImageKitFile = onCall(async (request) => {
  const { fileId, storageType } = request.data;

  if (!fileId) {
    throw new Error("fileId is required.");
  }

  if (!storageType) {
    throw new Error("storageType is required.");
  }

  try {
    const imagekit = getImageKit(storageType);

    await imagekit.files.delete(fileId);

    return {
      success: true,
      message: "Image deleted successfully",
    };
  } catch (e) {
    console.error(e);

    throw new Error(e.message);
  }
});

exports.sendPushNotification = onCall(async (request) => {
  const { title, body, tokens, data } = request.data;

  if (!title || !body || !tokens || !Array.isArray(tokens) || tokens.length === 0) {
    throw new Error("title, body, and a non-empty array of tokens are required.");
  }

  const message = {
    notification: {
      title,
      body,
    },
    data: data || {},
    tokens: tokens,
  };

  try {
    const response = await admin.messaging().sendEachForMulticast(message);
    return {
      success: true,
      successCount: response.successCount,
      failureCount: response.failureCount,
      responses: response.responses,
    };
  } catch (error) {
    console.error("Error sending push notification:", error);
    throw new Error(error.message);
  }
});

exports.processNotification = onDocumentCreated("notifications/{notificationId}", async (event) => {
  const snapshot = event.data;
  if (!snapshot) return;
  const data = snapshot.data();
  
  if (data.status !== 'pending') return;

  await snapshot.ref.update({ status: 'processing' });

  let tokens = [];
  try {
    const audience = data.audience;
    let collectionsToQuery = [];

    if (audience === 'all_users') collectionsToQuery = ['users'];
    else if (audience === 'all_workers') collectionsToQuery = ['workers'];
    else if (audience === 'all_drivers') collectionsToQuery = ['drivers'];
    else if (audience === 'all') collectionsToQuery = ['users', 'workers', 'drivers'];

    for (const coll of collectionsToQuery) {
      const snap = await admin.firestore().collection(coll).get();
      snap.forEach(doc => {
        const docData = doc.data();
        if (docData.fcmToken) {
           tokens.push(docData.fcmToken);
        }
      });
    }

    let successCount = 0;
    let failureCount = 0;

    if (tokens.length > 0) {
      const message = {
        notification: {
          title: data.title || '',
          body: data.message || '',
        },
        tokens: tokens,
      };

      if (data.image_url) {
        message.notification.imageUrl = data.image_url;
      }

      // FCM limit is 500 tokens per multicast
      for (let i = 0; i < tokens.length; i += 500) {
        const chunk = tokens.slice(i, i + 500);
        const chunkMessage = { ...message, tokens: chunk };
        const response = await admin.messaging().sendEachForMulticast(chunkMessage);
        successCount += response.successCount;
        failureCount += response.failureCount;
      }
    }

    await snapshot.ref.update({
      status: 'sent',
      totalRecipients: tokens.length,
      successCount: successCount,
      failureCount: failureCount,
      sentAt: admin.firestore.FieldValue.serverTimestamp()
    });

  } catch (error) {
    console.error("Error processing notification:", error);
    await snapshot.ref.update({
      status: 'failed',
      error: error.message
    });
  }
});

const axios = require("axios");
const translationMemoryCache = new Map();

async function performTranslate(text, targetLang, sourceLang = "en") {
  if (!text || typeof text !== "string" || !text.trim()) return "";
  const trimmed = text.trim();
  const cacheKey = `${sourceLang}_${targetLang}_${trimmed}`;

  if (translationMemoryCache.has(cacheKey)) {
    return translationMemoryCache.get(cacheKey);
  }
  if (sourceLang.toLowerCase() === targetLang.toLowerCase()) {
    return trimmed;
  }

  const url = `https://translate.googleapis.com/translate_a/single?client=gtx&sl=${encodeURIComponent(sourceLang)}&tl=${encodeURIComponent(targetLang)}&dt=t&q=${encodeURIComponent(trimmed)}`;
  const response = await axios.get(url, { timeout: 10000 });
  if (response.data && Array.isArray(response.data[0])) {
    const translatedParts = response.data[0]
      .map((item) => (item && item[0] ? item[0] : ""))
      .join("");
    const finalResult = translatedParts || trimmed;
    translationMemoryCache.set(cacheKey, finalResult);
    return finalResult;
  }
  return trimmed;
}

exports.translateContent = onCall(async (request) => {
  // Ensure authenticated user
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required to translate content.");
  }

  const { fields, targetLanguages = ["en", "ml", "hi"], sourceLanguage = "en" } = request.data || {};
  if (!fields || typeof fields !== "object") {
    throw new HttpsError("invalid-argument", "fields map is required.");
  }

  const results = {};
  for (const lang of targetLanguages) {
    results[lang] = {};
  }

  const promises = [];
  for (const [key, value] of Object.entries(fields)) {
    if (typeof value !== "string") continue;
    for (const targetLang of targetLanguages) {
      if (targetLang.toLowerCase() === sourceLanguage.toLowerCase()) {
        results[targetLang][key] = value;
      } else {
        promises.push(
          performTranslate(value, targetLang, sourceLanguage)
            .then((tr) => {
              results[targetLang][key] = tr;
            })
            .catch((err) => {
              console.error(`Translate error for ${key} -> ${targetLang}:`, err);
              results[targetLang][key] = value;
            })
        );
      }
    }
  }

  await Promise.all(promises);

  return {
    success: true,
    translations: results,
    status: "completed",
  };
});



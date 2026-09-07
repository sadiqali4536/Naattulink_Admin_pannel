import 'package:cloud_firestore/cloud_firestore.dart';
import 'image_storage_type.dart';
import 'imagekit_config.dart';

class ImageKitConfigManager {
  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  static final Map<ImageStorageType, ImageKitConfig> _configs = {};

  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;

    final snapshot = await _firestore
        .collection('imagekit_providers')
        .where('enabled', isEqualTo: true)
        .get();

    for (final doc in snapshot.docs) {
      final data = doc.data();

      final storageTypeString = data['storageType']?.toString();

      final storageType = _storageTypeFromString(storageTypeString);

      if (storageType == null) continue;

      _configs[storageType] = ImageKitConfig(
        publicKey: data['publicKey']?.toString() ?? '',
        privateKey: '', // NEVER expose private key
        urlEndpoint: data['urlEndpoint']?.toString() ?? '',
        defaultFolder: data['defaultFolder']?.toString() ?? '',
        accountName: data['accountName']?.toString() ??
            data['name']?.toString() ??
            '',
      );
    }

    _initialized = true;
  }

  static ImageKitConfig getConfig(ImageStorageType storageType) {
    final config = _configs[storageType];

    if (config == null) {
      throw Exception(
        'No enabled ImageKit provider found for $storageType',
      );
    }

    return config;
  }

  static ImageStorageType? _storageTypeFromString(String? value) {
    switch (value) {
      case 'banners':
        return ImageStorageType.banners;
      case 'services':
        return ImageStorageType.services;
      case 'products':
        return ImageStorageType.products;
      case 'workers':
        return ImageStorageType.workers;
      default:
        return null;
    }
  }

  static void clearCache() {
    _configs.clear();
    _initialized = false;
  }
}

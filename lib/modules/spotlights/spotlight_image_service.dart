import 'dart:typed_data';
import '../../../core/imagekit/imagekit_models.dart';
import '../../../services/imagekit_service.dart';
import '../../../core/imagekit/image_storage_type.dart';

class SpotlightImageService {
  final _service = ImageKitService();

  Future<ImageKitUploadResult> uploadBanner({
    required Uint8List imageBytes,
    required String fileName,
    void Function(double progress)? onProgress,
  }) async {
    return await _service.uploadImage(
      storageType: ImageStorageType.banners,
      imageBytes: imageBytes,
      fileName: fileName,
      onProgress: onProgress,
    );
  }

  Future<void> deleteBanner(String imageFileId, String providerId) async {
    await _service.deleteImage(
      storageType: ImageStorageType.banners,
      imageFileId: imageFileId,
      providerId: providerId,
    );
  }

  Future<ImageKitUploadResult> replaceBanner({
    required String? oldImageFileId,
    required String? oldProviderId,
    required Uint8List imageBytes,
    required String fileName,
    void Function(double progress)? onProgress,
  }) async {
    if (oldImageFileId != null && oldImageFileId.isNotEmpty && oldProviderId != null && oldProviderId.isNotEmpty) {
      try {
        await deleteBanner(oldImageFileId, oldProviderId);
      } catch (e) {
        print("Error deleting old banner image: $e");
      }
    }
    return await uploadBanner(
      imageBytes: imageBytes,
      fileName: fileName,
      onProgress: onProgress,
    );
  }
}

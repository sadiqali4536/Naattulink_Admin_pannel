import 'dart:typed_data';
import '../../../core/imagekit/imagekit_models.dart';
import '../../../services/imagekit_service.dart';
import '../../../core/imagekit/image_storage_type.dart';

/// Service for handling Advertisement Image uploads using centralized ImageKitService.
class AdvertisementImageService {
  final _service = ImageKitService();


  /// Uploads a banner image to ImageKit.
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

  /// Uploads a local product image for ads to ImageKit.
  Future<ImageKitUploadResult> uploadLocalProduct({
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

  /// Deletes a banner image from ImageKit using its fileId and the providerId that originally uploaded it.
  Future<void> deleteBanner(String imageFileId, String providerId) async {
    await _service.deleteImage(
      storageType: ImageStorageType.banners,
      imageFileId: imageFileId,
      providerId: providerId,
    );
  }

  /// Replaces a banner image by deleting the old one (if fileId provided) and uploading a new one.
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

  /// Deletes a local product image from ImageKit using its fileId and the providerId that originally uploaded it.
  Future<void> deleteLocalProduct(String imageFileId, String providerId) async {
    await _service.deleteImage(
      storageType: ImageStorageType.banners,
      imageFileId: imageFileId,
      providerId: providerId,
    );
  }

  /// Replaces a local product image by deleting the old one (if fileId provided) and uploading a new one.
  Future<ImageKitUploadResult> replaceLocalProduct({
    required String? oldImageFileId,
    required String? oldProviderId,
    required Uint8List imageBytes,
    required String fileName,
    void Function(double progress)? onProgress,
  }) async {
    if (oldImageFileId != null && oldImageFileId.isNotEmpty && oldProviderId != null && oldProviderId.isNotEmpty) {
      try {
        await deleteLocalProduct(oldImageFileId, oldProviderId);
      } catch (e) {
        print("Error deleting old local product image: $e");
      }
    }
    return await uploadLocalProduct(
      imageBytes: imageBytes,
      fileName: fileName,
      onProgress: onProgress,
    );
  }
}

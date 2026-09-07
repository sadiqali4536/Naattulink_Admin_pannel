import 'dart:typed_data';
import '../../../core/imagekit/imagekit_models.dart';
import '../../../services/imagekit_service.dart';
import '../../../core/imagekit/image_storage_type.dart';

/// Service for handling Product Image uploads using centralized ImageKitService.
class ProductImageService {
  final _service = ImageKitService();
  

  /// Uploads a product image to ImageKit.
  Future<ImageKitUploadResult> uploadProductImage({
    required Uint8List imageBytes,
    required String fileName,
    void Function(double progress)? onProgress,
  }) async {
    return await _service.uploadImage(
      storageType: ImageStorageType.products,
      imageBytes: imageBytes,
      fileName: fileName,
      onProgress: onProgress,
    );
  }

  /// Deletes a product image from ImageKit using its fileId and the providerId that uploaded it.
  Future<void> deleteProductImage(String fileId, String providerId) async {
    await _service.deleteImage(
      storageType: ImageStorageType.products,
      imageFileId: fileId,
      providerId: providerId,
    );
  }
}

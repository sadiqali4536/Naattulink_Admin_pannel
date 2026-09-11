import 'dart:developer';
import 'dart:typed_data';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/api_config.dart';
import '../core/imagekit/image_storage_type.dart';
import '../core/imagekit/imagekit_base_service.dart';
import '../core/imagekit/imagekit_models.dart';

class ImageKitService {
  static final ImageKitService _instance = ImageKitService._internal();
  factory ImageKitService() => _instance;
  ImageKitService._internal();

  /// Uploads an image by retrieving temporary upload credentials from Vercel.
  Future<ImageKitUploadResult> uploadImage({
    required ImageStorageType storageType,
    required Uint8List imageBytes,
    required String fileName,
    String? folder,
    void Function(double progress)? onProgress,
  }) async {
    try {
      // 1. Get Auth credentials from backend
      final authUri = Uri.parse(
        '${ApiConfig.imageKitApi}/auth?storageType=${storageType.name}',
      );
      final authResponse = await http.get(authUri);

      if (authResponse.statusCode != 200) {
        throw Exception('Failed to get ImageKit auth: ${authResponse.body}');
      }

      final authData = jsonDecode(authResponse.body);
      final token = authData['token'] as String;
      final signature = authData['signature'] as String;
      final expire = authData['expire'] as int;
      final publicKey = authData['publicKey'] as String;
      final providerId = authData['providerId'] as String;
      final defaultFolder = authData['defaultFolder'] as String;

      log('[ImageKit] storageType: ${storageType.name}');
      log('[ImageKit] providerId: $providerId');
      log('[ImageKit] publicKey: $publicKey');

      // 2. Upload image using retrieved auth params
      final service = ImageKitBaseService();
      final uploadFolder = folder ?? defaultFolder;
      final safeName = service.generateFileName(fileName, storageType.name);

      log('[ImageKit] upload started');
      final result = await service.uploadImage(
        imageBytes: imageBytes,
        fileName: safeName,
        folder: uploadFolder,
        token: token,
        signature: signature,
        expire: expire,
        publicKey: publicKey,
        providerId: providerId,
        onProgress: onProgress,
      );
      log('[ImageKit] upload completed');

      // 3. Securely log the upload on the backend
      try {
        final logUri = Uri.parse('${ApiConfig.imageKitApi}/logUpload');
        await http.post(
          logUri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'providerId': providerId,
            'fileId': result.imageFileId,
          }),
        );
      } catch (logError) {
        log('Failed to log upload for usage tracking: $logError');
      }

      _logOperation(
        operation: 'UPLOAD',
        storageType: storageType,
        providerId: providerId,
        folder: uploadFolder,
        fileId: result.imageFileId,
        imageUrl: result.imageUrl,
        status: 'SUCCESS',
      );

      return result;
    } catch (e) {
      _logOperation(
        operation: 'UPLOAD',
        storageType: storageType,
        providerId: 'Unknown',
        folder: folder ?? 'Unknown',
        status: 'FAILED',
        error: e.toString(),
      );
      rethrow;
    }
  }

  /// Deletes an image via the Vercel backend.
  Future<void> deleteImage({
    required ImageStorageType storageType,
    required String imageFileId,
    required String providerId,
    int retryCount = 0,
  }) async {
    try {
      final service = ImageKitBaseService();
      await service.deleteImage(imageFileId, providerId);

      _logOperation(
        operation: 'DELETE',
        storageType: storageType,
        providerId: providerId,
        fileId: imageFileId,
        status: 'SUCCESS',
      );
    } catch (e) {
      _logOperation(
        operation: 'DELETE',
        storageType: storageType,
        providerId: providerId,
        fileId: imageFileId,
        status: 'FAILED',
        error: e.toString(),
      );

      if (retryCount < 2) {
        log(
          'Retrying delete operation for file $imageFileId... (Attempt ${retryCount + 1})',
        );
        await Future.delayed(const Duration(seconds: 2));
        return deleteImage(
          storageType: storageType,
          imageFileId: imageFileId,
          providerId: providerId,
          retryCount: retryCount + 1,
        );
      }

      rethrow;
    }
  }

  void _logOperation({
    required String operation,
    required ImageStorageType storageType,
    required String providerId,
    String? folder,
    String? fileId,
    String? imageUrl,
    String? documentId,
    required String status,
    String? error,
  }) {
    final timestamp = DateTime.now().toIso8601String();
    log('''
================= IMAGEKIT $operation =================
Timestamp: $timestamp
Storage Type: ${storageType.name}
Provider ID: $providerId
${folder != null ? 'Folder: $folder\n' : ''}${fileId != null ? 'File ID: $fileId\n' : ''}${imageUrl != null ? 'Image URL: $imageUrl\n' : ''}${documentId != null ? 'Document ID: $documentId\n' : ''}Status: $status
${error != null ? 'Error: $error\n' : ''}=======================================================
''');
  }
}

import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'imagekit_models.dart';
import 'imagekit_exceptions.dart';
import '../config/api_config.dart';

class ImageKitBaseService {
  static const int maxFileSizeBytes = 10 * 1024 * 1024;
  static const List<String> allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];
  static const String _uploadUrl = 'https://upload.imagekit.io/api/v1/files/upload';

  /// Uploads [imageBytes] to ImageKit using client-side authentication.
  Future<ImageKitUploadResult> uploadImage({
    required Uint8List imageBytes,
    required String fileName,
    required String folder,
    required String token,
    required String signature,
    required int expire,
    required String publicKey,
    required String providerId,
    void Function(double progress)? onProgress,
  }) async {
    if (imageBytes.lengthInBytes > maxFileSizeBytes) {
      throw ImageKitUploadException(
        'Image exceeds 10 MB limit (${(imageBytes.lengthInBytes / (1024 * 1024)).toStringAsFixed(2)} MB).',
      );
    }

    final uri = Uri.parse(_uploadUrl);
    final formattedFolder = folder.startsWith('/') ? folder : '/$folder';

    final request = http.MultipartRequest('POST', uri)
      ..fields['fileName'] = fileName
      ..fields['folder'] = formattedFolder
      ..fields['publicKey'] = publicKey
      ..fields['signature'] = signature
      ..fields['expire'] = expire.toString()
      ..fields['token'] = token
      ..files.add(
        http.MultipartFile.fromBytes('file', imageBytes, filename: fileName),
      );

    onProgress?.call(0.05);

    try {
      final streamedResponse = await request.send();

      int received = 0;
      final total = streamedResponse.contentLength ?? 1;
      final chunks = <int>[];

      await for (final chunk in streamedResponse.stream) {
        chunks.addAll(chunk);
        received += chunk.length;
        onProgress?.call((received / total).clamp(0.0, 0.90));
      }

      onProgress?.call(1.0);
      final responseBody = utf8.decode(chunks);

      if (streamedResponse.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(responseBody);
        final result = ImageKitUploadResult.fromJson(data, providerId);
        
        if (result.imageUrl.isNotEmpty && result.imageFileId.isNotEmpty) {
          return result;
        }
        throw ImageKitUploadException('Upload succeeded but missing URL or fileId in response.');
      } else {
        String errorMessage = 'HTTP ${streamedResponse.statusCode}';
        try {
          final Map<String, dynamic> errData = json.decode(responseBody);
          errorMessage = errData['message'] ?? errData['error'] ?? errorMessage;
        } catch (_) {
          errorMessage = '$errorMessage — $responseBody';
        }
        throw ImageKitUploadException('ImageKit upload failed: $errorMessage');
      }
    } catch (e) {
      if (e is ImageKitException) rethrow;
      throw ImageKitUploadException('Network error during upload: $e');
    }
  }

  /// Deletes an image from ImageKit via backend.
  Future<void> deleteImage(String imageFileId, String providerId) async {
    if (imageFileId.isEmpty) {
      throw const ImageKitDeleteException('File ID cannot be empty');
    }
    
    // Call the Vercel backend to delete the image securely.
    final uri = Uri.parse('${ApiConfig.imageKitApi}/deleteImage');
    
    try {
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fileId': imageFileId,
          'providerId': providerId,
        }),
      );

      if (response.statusCode != 200) {
        String errorMessage = 'HTTP ${response.statusCode}';
        try {
          final Map<String, dynamic> errData = json.decode(response.body);
          errorMessage = errData['message'] ?? errData['error'] ?? errorMessage;
        } catch (_) {
          errorMessage = '$errorMessage — ${response.body}';
        }
        throw ImageKitDeleteException('ImageKit delete failed: $errorMessage');
      }
    } catch (e) {
      if (e is ImageKitException) rethrow;
      throw ImageKitDeleteException('Network error during delete: $e');
    }
  }

  String generateFileName(String originalName, String prefix) {
    final ext = originalName.split('.').last.toLowerCase();
    return '${prefix}_${DateTime.now().millisecondsSinceEpoch}.$ext';
  }

  static bool isAllowedExtension(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    return allowedExtensions.contains(ext);
  }
}

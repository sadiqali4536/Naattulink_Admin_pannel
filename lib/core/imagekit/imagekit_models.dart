class ImageKitUploadResult {
  final String imageUrl;
  final String imageFileId;
  final String providerId;

  const ImageKitUploadResult({
    required this.imageUrl,
    required this.imageFileId,
    required this.providerId,
  });

  factory ImageKitUploadResult.fromJson(Map<String, dynamic> json, String providerId) {
    return ImageKitUploadResult(
      imageUrl: json['url'] as String? ?? '',
      imageFileId: json['fileId'] as String? ?? '',
      providerId: providerId,
    );
  }
}

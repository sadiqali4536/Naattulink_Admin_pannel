import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:swiftclean_admin/modules/products/product_image_service.dart';

class ProductImagePicker extends StatefulWidget {
  final List<dynamic> initialImages;
  final List<dynamic> initialMetadata;
  final Function(List<String> images, List<Map<String, dynamic>> metadata)
      onImagesChanged;
  final ProductImageService imageService;

  const ProductImagePicker({
    super.key,
    required this.initialImages,
    required this.initialMetadata,
    required this.onImagesChanged,
    required this.imageService,
  });

  @override
  State<ProductImagePicker> createState() => _ProductImagePickerState();
}

class _ProductImagePickerState extends State<ProductImagePicker> {
  // We'll store uploaded images here.
  // Each map will contain: imageUrl, imageFileId, providerId
  late List<Map<String, dynamic>> _images;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _images = [];
    if (widget.initialMetadata.isNotEmpty) {
      for (var meta in widget.initialMetadata) {
        _images.add(Map<String, dynamic>.from(meta));
      }
    } else if (widget.initialImages.isNotEmpty) {
      // For backward compatibility if only URLs exist
      for (var url in widget.initialImages) {
        _images.add({'imageUrl': url.toString()});
      }
    }
  }

  void _notifyChanges() {
    final List<String> urls = _images.map((e) => e['imageUrl'] as String).toList();
    widget.onImagesChanged(urls, _images);
  }

  Future<void> _pickAndUploadImages() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
        allowMultiple: true,
      );

      if (result != null && result.files.isNotEmpty) {
        int availableSlots = 4 - _images.length;
        if (availableSlots <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Maximum 4 images allowed (1 cover + 3 product)")),
          );
          return;
        }

        var filesToProcess = result.files;
        if (filesToProcess.length > availableSlots) {
          filesToProcess = filesToProcess.sublist(0, availableSlots);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Only the first $availableSlots images were added to keep the limit of 4.")),
          );
        }

        setState(() {
          _isUploading = true;
        });

        for (var file in filesToProcess) {
          if (file.bytes != null) {
            final fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';
            
            final uploadResult = await widget.imageService.uploadProductImage(
              imageBytes: file.bytes!,
              fileName: fileName,
            );

            _images.add({
              'imageUrl': uploadResult.imageUrl,
              'imageFileId': uploadResult.imageFileId,
              'providerId': uploadResult.providerId,
              'storageType': 'seller_product',
            });
          }
        }

        setState(() {
          _isUploading = false;
        });
        _notifyChanges();
      }
    } catch (e) {
      setState(() {
        _isUploading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error uploading images: $e")),
        );
      }
    }
  }

  Future<void> _removeImage(int index) async {
    final image = _images[index];
    setState(() {
      _images.removeAt(index);
    });
    _notifyChanges();

    // Optionally delete from ImageKit to save space
    if (image.containsKey('imageFileId') && image.containsKey('providerId')) {
      try {
        await widget.imageService.deleteProductImage(
          image['imageFileId'],
          image['providerId'],
        );
      } catch (e) {
        debugPrint("Failed to delete image from backend: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            ElevatedButton.icon(
              onPressed: (_isUploading || _images.length >= 4) ? null : _pickAndUploadImages,
              icon: _isUploading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_rounded, size: 18),
              label: Text(_isUploading ? "Uploading..." : "Add Images"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF1F5F9),
                foregroundColor: const Color(0xFF1E293B),
                elevation: 0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          "1 cover image, up to 3 product images. Total 4 max.",
          style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF64748B)),
        ),
        const SizedBox(height: 16),
        if (_images.isEmpty)
          Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_photo_alternate_outlined,
                      color: Color(0xFF94A3B8), size: 40),
                  const SizedBox(height: 8),
                  Text(
                    "No images uploaded",
                    style: GoogleFonts.inter(color: const Color(0xFF94A3B8)),
                  ),
                ],
              ),
            ),
          )
        else
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: List.generate(_images.length, (index) {
              final imgUrl = _images[index]['imageUrl'];
              return Stack(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: index == 0
                            ? const Color(0xFF3B82F6)
                            : const Color(0xFFE2E8F0),
                        width: index == 0 ? 2 : 1,
                      ),
                      image: DecorationImage(
                        image: NetworkImage(imgUrl),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  if (index == 0)
                    Positioned(
                      top: 4,
                      left: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF3B82F6),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          "COVER",
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: InkWell(
                      onTap: () => _removeImage(index),
                      child: Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        child: const Icon(
                          Icons.cancel,
                          color: Colors.red,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
      ],
    );
  }
}

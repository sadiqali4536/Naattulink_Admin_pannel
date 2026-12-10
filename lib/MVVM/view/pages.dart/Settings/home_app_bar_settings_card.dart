import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:swiftclean_admin/MVVM/model/models/admin_model.dart';
import 'package:swiftclean_admin/MVVM/utils/rbac_session.dart';
import 'package:swiftclean_admin/core/imagekit/image_storage_type.dart';
import 'package:swiftclean_admin/services/imagekit_service.dart';

class HomeAppBarSettingsCard extends StatefulWidget {
  const HomeAppBarSettingsCard({super.key});

  @override
  State<HomeAppBarSettingsCard> createState() => _HomeAppBarSettingsCardState();
}

class _HomeAppBarSettingsCardState extends State<HomeAppBarSettingsCard> {
  final _session = RbacSession();
  String _appBarBgType = 'color';
  String _appBarImageUrl = '';
  bool _isUploadingAppBar = false;
  bool _isSavingAppBar = false;
  BoxFit _previewFit = BoxFit.cover;
  String _previewDevice = 'Desktop';

  static const String _dimensionsText = '''Image Dimensions: 1920 × 600 px
Aspect Ratio: 16:5
Format: WebP
Fit: Cover
Orientation: Landscape''';

  static const String _aiPromptText =
      'Create a premium, professional developer portfolio website hero background image. Resolution: 1920 × 600 pixels, landscape orientation, 16:5 aspect ratio. Design a visually appealing, modern technology-themed background suitable for a Flutter developer portfolio. Use elegant gradients, subtle abstract technology elements, sophisticated lighting and clean composition. Keep the central content area visually uncluttered so that website text and navigation elements remain readable. Ensure the design works as a full-width background image with cover fitting. Do not include text, logos, watermarks or UI elements.';

  bool _canEdit() {
    return _session.hasPermission(Modules.settings, Perms.edit);
  }

  Future<void> _copyToClipboard(String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.green),
      );
    }
  }

  Future<void> _pickAndUploadAppBarImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      if (file.bytes == null) return;

      if (file.bytes!.length > 500 * 1024 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Note: Image is over 500 KB. Recommended size is under 500 KB for fast loading.',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }

      if (file.bytes!.length > 5 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Image must be smaller than 5 MB.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      setState(() => _isUploadingAppBar = true);
      final uploadRes = await ImageKitService().uploadImage(
        storageType: ImageStorageType.banners,
        imageBytes: file.bytes!,
        fileName: 'appbar_${DateTime.now().millisecondsSinceEpoch}_${file.name}',
      );

      await FirebaseFirestore.instance
          .collection('site_settings')
          .doc('home_page')
          .set({
            'appBar': {
              'backgroundType': 'image',
              'backgroundColor': '#0F2E5A',
              'imageUrl': uploadRes.imageUrl,
              'imageFileId': uploadRes.imageFileId,
              'updatedAt': FieldValue.serverTimestamp(),
            },
          }, SetOptions(merge: true));

      if (mounted) {
        setState(() {
          _appBarBgType = 'image';
          _appBarImageUrl = uploadRes.imageUrl;
          _isUploadingAppBar = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Home Page App Bar image published!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingAppBar = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _confirmRemoveHomeAppBarImage() {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Remove App Bar Image?'),
            content: const Text(
              'This will restore the default #0F2E5A background color on the Home Page App Bar.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _removeHomeAppBarImage();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Remove'),
              ),
            ],
          ),
    );
  }

  Future<void> _removeHomeAppBarImage() async {
    setState(() => _isSavingAppBar = true);
    try {
      await FirebaseFirestore.instance
          .collection('site_settings')
          .doc('home_page')
          .set({
            'appBar': {
              'backgroundType': 'color',
              'backgroundColor': '#0F2E5A',
              'imageUrl': '',
              'imageFileId': '',
              'updatedAt': FieldValue.serverTimestamp(),
            },
          }, SetOptions(merge: true));

      if (mounted) {
        setState(() {
          _appBarBgType = 'color';
          _appBarImageUrl = '';
          _isSavingAppBar = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('App Bar restored to default color.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSavingAppBar = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  double _previewWidth() {
    switch (_previewDevice) {
      case 'Mobile':
        return 360;
      case 'Tablet':
        return 640;
      default:
        return double.infinity;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: StreamBuilder<DocumentSnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('site_settings')
                .doc('home_page')
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasData &&
              snapshot.data!.exists &&
              !_isUploadingAppBar &&
              !_isSavingAppBar) {
            final data = snapshot.data!.data() as Map<String, dynamic>?;
            final appBar = data?['appBar'] as Map<String, dynamic>?;
            if (appBar != null) {
              _appBarBgType = appBar['backgroundType']?.toString() ?? 'color';
              _appBarImageUrl = appBar['imageUrl']?.toString() ?? '';
              _previewFit =
                  appBar['imageFit'] == 'contain'
                      ? BoxFit.contain
                      : BoxFit.cover;
            }
          }

          final bool activeHasImage =
              _appBarBgType == 'image' && _appBarImageUrl.isNotEmpty;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Home Page App Bar Settings',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Customize the Home Page App Bar background with an ImageKit-hosted image or restore the default #0F2E5A color.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),

              // 1. Current App Bar Background Preview (Responsive)
              Center(
                child: SizedBox(
                  width: _previewWidth(),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(24),
                      bottomRight: Radius.circular(24),
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(12),
                    ),
                    child: Container(
                      height: 130,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F2E5A),
                        image:
                            activeHasImage
                                ? DecorationImage(
                                  image: NetworkImage(_appBarImageUrl),
                                  fit: _previewFit,
                                )
                                : null,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color:
                              activeHasImage
                                  ? Colors.black.withValues(alpha: 0.28)
                                  : Colors.transparent,
                        ),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 18,
                              backgroundColor: Color(0xFFFFB800),
                              child: Text(
                                'N',
                                style: TextStyle(
                                  color: Color(0xFF0F2E5A),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'NaattuLink Home App Bar',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                activeHasImage ? 'Image Mode' : 'Default Color',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Responsive & Fit Preview Controls
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Preview:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  for (final dev in ['Desktop', 'Tablet', 'Mobile'])
                    ChoiceChip(
                      label: Text(dev, style: const TextStyle(fontSize: 11)),
                      selected: _previewDevice == dev,
                      onSelected: (_) => setState(() => _previewDevice = dev),
                    ),
                  const SizedBox(width: 12),
                  const Text(
                    'Fit:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  ChoiceChip(
                    label: const Text('Cover', style: TextStyle(fontSize: 11)),
                    selected: _previewFit == BoxFit.cover,
                    onSelected: (_) async {
                      setState(() => _previewFit = BoxFit.cover);
                      if (_canEdit()) {
                        await FirebaseFirestore.instance
                            .collection('site_settings')
                            .doc('home_page')
                            .set({
                              'appBar': {'imageFit': 'cover'},
                            }, SetOptions(merge: true));
                      }
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Contain', style: TextStyle(fontSize: 11)),
                    selected: _previewFit == BoxFit.contain,
                    onSelected: (_) async {
                      setState(() => _previewFit = BoxFit.contain);
                      if (_canEdit()) {
                        await FirebaseFirestore.instance
                            .collection('site_settings')
                            .doc('home_page')
                            .set({
                              'appBar': {'imageFit': 'contain'},
                            }, SetOptions(merge: true));
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 2. Upload / Replace / Remove Controls
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  ElevatedButton.icon(
                    onPressed:
                        (_isUploadingAppBar || !_canEdit())
                            ? null
                            : _pickAndUploadAppBarImage,
                    icon:
                        _isUploadingAppBar
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Icon(Icons.cloud_upload_outlined, size: 18),
                    label: Text(
                      _isUploadingAppBar
                          ? 'Uploading...'
                          : (activeHasImage ? 'Replace Image' : 'Upload Image'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F2E5A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                  ),
                  if (activeHasImage)
                    OutlinedButton.icon(
                      onPressed:
                          (_isSavingAppBar || !_canEdit())
                              ? null
                              : _confirmRemoveHomeAppBarImage,
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: Colors.red,
                      ),
                      label: const Text(
                        'Remove Image',
                        style: TextStyle(color: Colors.red),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),

              // 3. Recommended Image Dimensions Card + Copy Buttons
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Recommended Image Dimensions',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 24,
                      runSpacing: 8,
                      children: const [
                        Text('Recommended width: 1920 px', style: TextStyle(fontSize: 12)),
                        Text('Recommended height: 600 px', style: TextStyle(fontSize: 12)),
                        Text('Aspect ratio: 16:5', style: TextStyle(fontSize: 12)),
                        Text('Recommended format: WebP', style: TextStyle(fontSize: 12)),
                        Text('Supported formats: PNG, JPG, JPEG, WebP', style: TextStyle(fontSize: 12)),
                        Text('Recommended file size: Under 500 KB', style: TextStyle(fontSize: 12)),
                        Text('Image fitting: Cover', style: TextStyle(fontSize: 12)),
                        Text('Image orientation: Landscape', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed:
                              () => _copyToClipboard(
                                _dimensionsText,
                                'Image dimensions copied successfully!',
                              ),
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Copy Dimensions'),
                        ),
                        ElevatedButton.icon(
                          onPressed:
                              () => _copyToClipboard(
                                _aiPromptText,
                                'AI Image Generation Prompt copied!',
                              ),
                          icon: const Icon(Icons.auto_awesome, size: 16),
                          label: const Text('Copy AI Image Generation Prompt'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0284C7),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

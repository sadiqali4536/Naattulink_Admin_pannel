import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:swiftclean_admin/services/admin_translation_service.dart';

class TranslationPreviewDialog extends StatefulWidget {
  final String title;
  final Map<String, String> originalFields; // e.g. {'name': 'Fresh Chicken', 'description': '...'}
  final Map<String, Map<String, String>> initialTranslations;
  final TranslationStatus initialStatus;
  final Future<void> Function(Map<String, Map<String, String>> finalTranslations, TranslationStatus status) onConfirm;

  const TranslationPreviewDialog({
    super.key,
    required this.title,
    required this.originalFields,
    required this.initialTranslations,
    this.initialStatus = TranslationStatus.completed,
    required this.onConfirm,
  });

  @override
  State<TranslationPreviewDialog> createState() => _TranslationPreviewDialogState();
}

class _TranslationPreviewDialogState extends State<TranslationPreviewDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late TranslationStatus _status;
  bool _isSaving = false;
  bool _isTranslating = false;

  // Controllers for each language: langCode -> fieldKey -> TextEditingController
  final Map<String, Map<String, TextEditingController>> _controllers = {
    'en': {},
    'ml': {},
    'hi': {},
  };

  final List<Map<String, String>> _tabs = [
    {'code': 'en', 'label': 'English', 'native': 'English'},
    {'code': 'ml', 'label': 'Malayalam', 'native': 'മലയാളം'},
    {'code': 'hi', 'label': 'Hindi', 'native': 'हिन्दी'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _status = widget.initialStatus;

    _initializeControllers(widget.initialTranslations);
  }

  void _initializeControllers(Map<String, Map<String, String>> translations) {
    for (var tab in _tabs) {
      final code = tab['code']!;
      final langMap = translations[code] ?? {};

      for (var fieldKey in widget.originalFields.keys) {
        final initialText = langMap[fieldKey] ??
            (code == 'en' ? (widget.originalFields[fieldKey] ?? '') : '');

        _controllers[code]![fieldKey] = TextEditingController(text: initialText);
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (var langMap in _controllers.values) {
      for (var c in langMap.values) {
        c.dispose();
      }
    }
    super.dispose();
  }

  Future<void> _retranslate() async {
    setState(() {
      _isTranslating = true;
      _status = TranslationStatus.processing;
    });

    try {
      final service = AdminTranslationService();
      // Read current English values as source
      final Map<String, String> currentEn = {};
      for (var entry in widget.originalFields.entries) {
        final ctrlVal = _controllers['en']?[entry.key]?.text.trim();
        currentEn[entry.key] = (ctrlVal != null && ctrlVal.isNotEmpty) ? ctrlVal : entry.value;
      }

      final translated = await service.translateFields(
        fields: currentEn,
        sourceLanguage: 'en',
        targetLanguages: ['en', 'ml', 'hi'],
      );

      for (var tab in _tabs) {
        final code = tab['code']!;
        if (code == 'en') continue;
        final res = translated[code] ?? {};
        res.forEach((k, v) {
          if (_controllers[code]?[k] != null && v.isNotEmpty) {
            _controllers[code]![k]!.text = v;
          }
        });
      }

      setState(() {
        _status = TranslationStatus.completed;
      });
    } catch (e) {
      setState(() {
        _status = TranslationStatus.failed;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Translation error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isTranslating = false;
        });
      }
    }
  }

  Color _getStatusColor() {
    switch (_status) {
      case TranslationStatus.pending:
        return const Color(0xFFE2E8F0);
      case TranslationStatus.processing:
        return const Color(0xFF3B82F6);
      case TranslationStatus.completed:
        return const Color(0xFF10B981);
      case TranslationStatus.failed:
        return const Color(0xFFEF4444);
    }
  }

  String _getStatusText() {
    switch (_status) {
      case TranslationStatus.pending:
        return 'Pending';
      case TranslationStatus.processing:
        return 'Processing';
      case TranslationStatus.completed:
        return 'Completed';
      case TranslationStatus.failed:
        return 'Failed';
    }
  }

  Future<void> _handleConfirm() async {
    setState(() {
      _isSaving = true;
    });

    try {
      final Map<String, Map<String, String>> finalTranslations = {};

      for (var tab in _tabs) {
        final code = tab['code']!;
        final Map<String, String> langData = {};

        _controllers[code]?.forEach((fieldKey, controller) {
          langData[fieldKey] = controller.text.trim();
        });

        finalTranslations[code] = langData;
      }

      await widget.onConfirm(finalTranslations, _status);

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save translations: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 8,
      backgroundColor: Colors.white,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700, maxHeight: 680),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
                border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F2E5A).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.translate_rounded, color: Color(0xFF0F2E5A), size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Review and edit translations for multilingual support',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Translation Status Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _getStatusColor().withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _getStatusColor()),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _getStatusColor(),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _getStatusText(),
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _getStatusColor(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context, false),
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                    splashRadius: 20,
                  ),
                ],
              ),
            ),

            // Tab bar for languages
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: TabBar(
                controller: _tabController,
                indicatorColor: const Color(0xFF0F2E5A),
                indicatorWeight: 3,
                labelColor: const Color(0xFF0F2E5A),
                unselectedLabelColor: const Color(0xFF64748B),
                labelStyle: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14),
                unselectedLabelStyle: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 14),
                tabs: _tabs.map((tab) {
                  return Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(tab['label']!),
                        const SizedBox(width: 6),
                        Text(
                          '(${tab['native']})',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),

            // Body: Tab View
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: _tabs.map((tab) {
                  final code = tab['code']!;
                  return _buildLanguageForm(code);
                }).toList(),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _isTranslating || _isSaving ? null : _retranslate,
                    icon: _isTranslating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded, size: 16),
                    label: Text(
                      _isTranslating ? 'Translating...' : 'Regenerate Translations',
                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0F2E5A),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context, false),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF64748B),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    child: Text('Cancel', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _handleConfirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F2E5A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : Text(
                            'Save All Translations',
                            style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageForm(String langCode) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: widget.originalFields.keys.map((fieldKey) {
          final isMultiline = fieldKey.toLowerCase().contains('description');
          final fieldLabel = _formatFieldLabel(fieldKey);
          final controller = _controllers[langCode]?[fieldKey];

          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      fieldLabel,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF334155),
                      ),
                    ),
                    if (langCode == 'en')
                      Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('Source', style: TextStyle(fontSize: 10, color: Color(0xFF475569))),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: controller,
                  maxLines: isMultiline ? 4 : 1,
                  style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF1E293B)),
                  decoration: InputDecoration(
                    hintText: 'Enter $fieldLabel ($langCode)',
                    hintStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 13),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    contentPadding: const EdgeInsets.all(14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF0F2E5A), width: 1.5),
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  String _formatFieldLabel(String key) {
    if (key == 'name' || key == 'productName' || key == 'service_name') {
      return 'Name';
    }
    if (key == 'description') {
      return 'Description';
    }
    return key[0].toUpperCase() + key.substring(1);
  }
}


import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:swiftclean_admin/MVVM/model/models/spotlight_model.dart';
import 'package:swiftclean_admin/modules/spotlights/spotlight_image_service.dart';
import 'package:swiftclean_admin/MVVM/view/pages.dart/Online%20Store/store_products.dart';
import 'package:swiftclean_admin/MVVM/view/pages.dart/Services/Services.dart';

class SpotlightFormDialog extends StatefulWidget {
  final SpotlightModel? existingSpotlight;
  final Function(SpotlightModel spotlight) onSave;

  const SpotlightFormDialog({
    super.key,
    this.existingSpotlight,
    required this.onSave,
  });

  @override
  State<SpotlightFormDialog> createState() => _SpotlightFormDialogState();
}

class _SpotlightFormDialogState extends State<SpotlightFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _imageService = SpotlightImageService();

  late String _title;
  late String _subtitle;
  late CampaignType _campaignType;
  late bool _isActive;
  late int _priority;
  late DateTime _startDate;
  late DateTime _endDate;

  String _bannerImageUrl = "";
  String _imageFileId = "";
  String _imageProviderId = "";
  Uint8List? _newImageBytes;
  String? _newImageName;

  List<String> _targetIds = [];
  Map<String, Map<String, dynamic>> _targetCache = {};

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final s = widget.existingSpotlight;
    _title = s?.title ?? "";
    _subtitle = s?.subtitle ?? "";
    _campaignType = s?.campaignType ?? CampaignType.product;
    _isActive = s?.isActive ?? true;
    _priority = s?.priority ?? 10;
    _startDate = s?.startDate ?? DateTime.now();
    _endDate = s?.endDate ?? DateTime.now().add(const Duration(days: 7));
    _bannerImageUrl = s?.bannerImageUrl ?? "";
    _imageFileId = s?.imageFileId ?? "";
    _imageProviderId = s?.imageProviderId ?? "";
    _targetIds = List.from(s?.targetIds ?? []);

    if (_targetIds.isNotEmpty) {
      _loadTargetData();
    }
  }

  Future<void> _loadTargetData() async {
    String collection = _getCollectionName(_campaignType);
    for (String id in _targetIds) {
      try {
        final doc =
            await FirebaseFirestore.instance
                .collection(collection)
                .doc(id)
                .get();
        if (doc.exists) {
          setState(() {
            _targetCache[id] = doc.data() as Map<String, dynamic>;
          });
        }
      } catch (e) {
        print("Error loading target $id: $e");
      }
    }
  }

  String _getCollectionName(CampaignType type) {
    switch (type) {
      case CampaignType.product:
        return "store_products";
      case CampaignType.service:
        return "services";
      case CampaignType.category:
        return "store_product_categories";
    }
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _newImageBytes = result.files.first.bytes;
        _newImageName = result.files.first.name;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_bannerImageUrl.isEmpty && _newImageBytes == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Banner image is required")));
      return;
    }
    if (_targetIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Select at least one target")),
      );
      return;
    }

    _formKey.currentState!.save();
    setState(() => _isSaving = true);

    try {
      String finalUrl = _bannerImageUrl;
      String finalFileId = _imageFileId;
      String finalProviderId = _imageProviderId;

      if (_newImageBytes != null) {
        final uploadResult = await _imageService.replaceBanner(
          oldImageFileId: _imageFileId,
          oldProviderId: _imageProviderId,
          imageBytes: _newImageBytes!,
          fileName:
              _newImageName ??
              "banner_${DateTime.now().millisecondsSinceEpoch}.jpg",
        );
        finalUrl = uploadResult.imageUrl;
        finalFileId = uploadResult.imageFileId;
        finalProviderId = uploadResult.providerId ?? "";
      }

      final s = SpotlightModel(
        id:
            widget.existingSpotlight?.id ??
            FirebaseFirestore.instance.collection('spotlights').doc().id,
        title: _title,
        subtitle: _subtitle,
        bannerImageUrl: finalUrl,
        imageFileId: finalFileId,
        imageProviderId: finalProviderId,
        campaignType: _campaignType,
        targetIds: _targetIds,
        isActive: _isActive,
        priority: _priority,
        startDate: _startDate,
        endDate: _endDate,
        createdAt: widget.existingSpotlight?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
        createdBy: widget.existingSpotlight?.createdBy ?? "admin",
        updatedBy: "admin",
      );

      widget.onSave(s);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _openTargetSelector() {
    showDialog(
      context: context,
      builder:
          (context) => _TargetSelectionDialog(
            campaignType: _campaignType,
            initialSelectedIds: _targetIds,
            onSelectionConfirmed: (selectedIds, cacheUpdates) {
              setState(() {
                _targetIds = selectedIds;
                _targetCache.addAll(cacheUpdates);
              });
            },
          ),
    );
  }

  Widget _buildTextFieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: const Color(0xFF475569),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 1.5),
      ),
    );
  }

  Widget _buildAIPromptSection() {
    final prompt = _generateAIPrompt();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildTextFieldLabel("AI Banner Prompt"),
            if (prompt != null)
              TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: prompt));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Prompt copied to clipboard")),
                  );
                },
                icon: const Icon(Icons.copy, size: 16),
                label: const Text(
                  "Copy Prompt",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF3B82F6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
              ),
          ],
        ),
        if (prompt == null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              "Select a Product, Service or Category to generate the AI banner prompt.",
              style: GoogleFonts.inter(
                color: Colors.grey.shade600,
                fontStyle: FontStyle.italic,
                fontSize: 13,
              ),
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              border: Border.all(color: const Color(0xFFBFDBFE)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(
              prompt,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: const Color(0xFF1E3A8A),
                height: 1.5,
              ),
            ),
          ),
      ],
    );
  }

  String? _generateAIPrompt() {
    if (_targetIds.isEmpty) return null;

    // Get target names
    List<String> names = [];
    for (String id in _targetIds) {
      final data = _targetCache[id];
      if (data != null) {
        if (_campaignType == CampaignType.product) {
          names.add(data['productName'] ?? 'Unknown Product');
        } else if (_campaignType == CampaignType.service) {
          names.add(data['service_name'] ?? 'Unknown Service');
        } else {
          names.add(data['title'] ?? data['name'] ?? 'Unknown Category');
        }
      }
    }
    if (names.isEmpty) return null;

    String targetName =
        names.first; // Just use the first selected target's name

    return '''Create a professional NaattuLink campaign banner promoting "$targetName".

Create a wide 16:9 landscape banner suitable for a modern e-commerce and local-services marketplace homepage.

REFERENCE IMAGE:

Use the provided selected Product/Service/Category image as the primary visual reference.

The generated banner must visually match the selected reference image.

Do NOT use a fixed color scheme for every banner.

Analyze the reference image and automatically derive a complementary visual color palette from the actual subject, including:

* Main subject colors
* Secondary colors
* Accent colors
* Background tones
* Lighting tones
* Supporting environmental colors

Use these colors naturally throughout the generated banner.

The color palette must change dynamically depending on the selected target.

For example:

* If the selected product is a blue car, create a visual environment using complementary blue, silver, white or related tones.
* If the selected product is a red perfume bottle, use elegant red, burgundy, black, warm neutral or complementary tones.
* If the selected product is a black smartphone, use sophisticated black, charcoal, silver or complementary tones.
* If the selected product is a gold product, use elegant warm neutral, champagne, beige and subtle gold tones.
* If the selected product is colorful, create a balanced palette based on its dominant colors.

Do NOT force the same navy/gold background on every banner.

MAIN VISUAL:

* Make "$targetName" the clear hero subject.
* Preserve the recognizable appearance, shape, proportions and important visual characteristics of the reference subject.
* If it is a PRODUCT, present the actual product in a premium commercial advertising environment.
* If it is a SERVICE, show a realistic professional technician/service provider performing or demonstrating the service.
* If it is a CATEGORY, create a visually rich composition representing the category and its relevant products or services.
* Use realistic, high-quality commercial photography.
* Make the selected target immediately recognizable.
* Improve the environment, lighting and presentation while keeping the actual target visually consistent with the reference image.

COLOR AND VISUAL HARMONY:

* Extract the dominant visual colors from the reference image.
* Build the banner's background and supporting elements around those colors.
* Use complementary and analogous colors where appropriate.
* Maintain strong contrast between the hero subject and background.
* Avoid colors that visually clash with the selected subject.
* The background should complement the product/service rather than overpower it.
* Lighting should naturally harmonize with the reference image.
* Shadows and reflections should use appropriate tones derived from the scene.
* Every generated banner should have a visually different color palette when the selected target has different colors.

NAATTULINK BRANDING:

NaattuLink branding should remain subtle and should NOT force a fixed background color.

Use NaattuLink brand colors #082B63 and #F5B400 only as subtle optional accent elements when they naturally complement the reference image.

Do NOT make navy and gold the dominant colors unless they naturally match the selected target.

The selected product/service image's visual identity has priority over the fixed brand palette.

COMPOSITION:

* Position the main "$targetName" visual primarily on the right side.
* Leave generous clean negative space on the left side for campaign title, description and CTA.
* Maintain strong visual hierarchy.
* Keep the hero subject large and clearly visible on mobile screens.
* Use balanced spacing.
* Create depth with realistic background elements, lighting and shadows.
* Keep the composition premium and uncluttered.
* Do not place important visual elements in the left text area.

BACKGROUND:

Create a background/environment that naturally complements the selected target.

Do not reuse the same background style for every campaign.

The background should be generated according to:

1. Target type
2. Reference image
3. Dominant colors
4. Product/service context
5. Premium commercial advertising style

Examples:

A car should have an automotive environment.

A perfume should have an elegant fragrance environment.

A washing machine service should have a clean modern home/service environment.

A smartphone should have a modern technology environment.

A clothing category should have a fashion-oriented environment.

IMPORTANT:

* Do NOT add any text.
* Do NOT add logos.
* Do NOT add prices.
* Do NOT add discount percentages.
* Do NOT add buttons.
* Do NOT add phone numbers.
* Do NOT add watermarks.
* Do NOT invent a completely different product.
* Do NOT change the important appearance of the reference product.
* Do NOT use the same background color for every banner.
* Do NOT use the same lighting color for every banner.
* Do NOT force NaattuLink Navy and Gold as the dominant colors.
* Do NOT overcrowd the banner.
* Do NOT place important visual elements in the left text area.
* Do NOT make the banner look like a generic template.

FINAL REQUIREMENT:

The generated banner must feel specifically designed for the selected "$targetName".

The subject, background, lighting, supporting elements and color palette should all be visually coordinated with the provided reference image.

Every different Product, Service or Category should be capable of producing a visually distinct campaign banner rather than repeatedly generating the same navy-and-gold design.

Output only the final 16:9 campaign banner image.''';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 600,
        height: 800,
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.existingSpotlight == null
                    ? "Create Spotlight"
                    : "Edit Spotlight",
                style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTextFieldLabel("Title *"),
                      TextFormField(
                        initialValue: _title,
                        decoration: _inputDecoration("Enter title"),
                        validator:
                            (v) => v == null || v.isEmpty ? "Required" : null,
                        onSaved: (v) => _title = v!.trim(),
                      ),
                      const SizedBox(height: 16),
                      _buildTextFieldLabel("Description"),
                      TextFormField(
                        initialValue: _subtitle,
                        decoration: _inputDecoration("Enter description"),
                        onSaved: (v) => _subtitle = v!.trim(),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildTextFieldLabel("Spotlight Type *"),
                                DropdownButtonFormField<CampaignType>(
                                  value: _campaignType,
                                  decoration: _inputDecoration("Select type"),
                                  items: const [
                                    DropdownMenuItem(
                                      value: CampaignType.product,
                                      child: Text("Product"),
                                    ),
                                    DropdownMenuItem(
                                      value: CampaignType.service,
                                      child: Text("Service"),
                                    ),
                                    DropdownMenuItem(
                                      value: CampaignType.category,
                                      child: Text("Category"),
                                    ),
                                  ],
                                  onChanged: (val) {
                                    if (val != null && val != _campaignType) {
                                      setState(() {
                                        _campaignType = val;
                                        _targetIds.clear();
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildTextFieldLabel("Priority"),
                                TextFormField(
                                  initialValue: _priority.toString(),
                                  decoration: _inputDecoration(
                                    "Enter priority",
                                  ),
                                  keyboardType: TextInputType.number,
                                  onSaved:
                                      (v) =>
                                          _priority =
                                              int.tryParse(v ?? "10") ?? 10,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Text(
                            "Active",
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w500,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Switch(
                            value: _isActive,
                            onChanged: (val) => setState(() => _isActive = val),
                            activeColor: const Color(0xFFFFC107),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Selected Targets (${_targetIds.length})",
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _openTargetSelector,
                            style: TextButton.styleFrom(
                              backgroundColor: const Color(0xFFFFF3CD),
                              foregroundColor: const Color(0xFFB45309),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text("Select Targets"),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_targetIds.isEmpty)
                        const Text(
                          "No targets selected.",
                          style: TextStyle(color: Colors.grey),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _targetIds.length,
                          itemBuilder: (context, index) {
                            String id = _targetIds[index];
                            var data = _targetCache[id];
                            if (data == null)
                              return ListTile(title: Text("Loading... $id"));

                            String name = "";
                            String? image;
                            String subtitle = "";
                            if (_campaignType == CampaignType.product) {
                              name = data['productName'] ?? 'Unknown Product';
                              image = data['imageUrl'];
                              subtitle =
                                  "₹${data['price'] ?? 0} | ${data['sellerName'] ?? data['storeName'] ?? ''}";
                            } else if (_campaignType == CampaignType.service) {
                              name = data['service_name'] ?? 'Unknown Service';
                              image = data['image'] ?? data['imageUrl'];
                              subtitle = data['category'] ?? '';
                            } else {
                              name =
                                  data['title'] ??
                                  data['name'] ??
                                  'Unknown Category';
                              image = data['image'] ?? data['imageUrl'];
                              subtitle = data['status'] ?? 'Active';
                            }

                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading:
                                    image != null && image.isNotEmpty
                                        ? Image.network(
                                          image,
                                          width: 50,
                                          height: 50,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (_, __, ___) =>
                                                  const Icon(Icons.image),
                                        )
                                        : const Icon(Icons.image, size: 50),
                                title: Text(name),
                                subtitle: Text(subtitle),
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.close,
                                    color: Colors.red,
                                  ),
                                  onPressed: () {
                                    setState(() => _targetIds.removeAt(index));
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      const SizedBox(height: 24),
                      _buildAIPromptSection(),
                      const SizedBox(height: 24),
                      _buildTextFieldLabel("Banner Image *"),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: _pickImage,
                        child: AspectRatio(
                          aspectRatio: 2.5,
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child:
                                _newImageBytes != null
                                    ? ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.memory(
                                        _newImageBytes!,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                    : (_bannerImageUrl.isNotEmpty
                                        ? ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: Image.network(
                                            _bannerImageUrl,
                                            fit: BoxFit.cover,
                                          ),
                                        )
                                        : Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Icon(
                                              Icons.upload_file,
                                              size: 32,
                                              color: Color(0xFF94A3B8),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              "Click to upload banner",
                                              style: GoogleFonts.inter(
                                                color: const Color(0xFF64748B),
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        )),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      "Cancel",
                      style: GoogleFonts.inter(color: const Color(0xFF475569)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFC107),
                      foregroundColor: const Color(0xFF1E293B),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child:
                        _isSaving
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF1E293B),
                              ),
                            )
                            : Text(
                              "Save",
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TargetSelectionDialog extends StatefulWidget {
  final CampaignType campaignType;
  final List<String> initialSelectedIds;
  final Function(
    List<String> selectedIds,
    Map<String, Map<String, dynamic>> cacheUpdates,
  )
  onSelectionConfirmed;

  const _TargetSelectionDialog({
    required this.campaignType,
    required this.initialSelectedIds,
    required this.onSelectionConfirmed,
  });

  @override
  State<_TargetSelectionDialog> createState() => _TargetSelectionDialogState();
}

class _TargetSelectionDialogState extends State<_TargetSelectionDialog> {
  String _searchQuery = "";
  List<String> _selectedIds = [];
  Map<String, Map<String, dynamic>> _loadedData = {};

  @override
  void initState() {
    super.initState();
    _selectedIds = List.from(widget.initialSelectedIds);
  }

  String _getCollectionName() {
    switch (widget.campaignType) {
      case CampaignType.product:
        return "store_products";
      case CampaignType.service:
        return "services";
      case CampaignType.category:
        return "store_product_categories";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 500,
        height: 700,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              "Select ${widget.campaignType.name}s",
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              decoration: InputDecoration(
                hintText: "Search by name, brand, or category...",
                hintStyle: GoogleFonts.inter(color: Colors.grey.shade400),
                prefixIcon: Icon(Icons.search, color: Colors.grey.shade500),
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFFFC107)),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onChanged:
                  (val) => setState(() => _searchQuery = val.toLowerCase()),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream:
                    FirebaseFirestore.instance
                        .collection(_getCollectionName())
                        .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData)
                    return const Center(child: CircularProgressIndicator());

                  var docs = snapshot.data!.docs;
                  if (_searchQuery.isNotEmpty) {
                    docs =
                        docs.where((d) {
                          var data = d.data() as Map<String, dynamic>;
                          String name =
                              (data['productName'] ??
                                      data['service_name'] ??
                                      data['title'] ??
                                      data['name'] ??
                                      "")
                                  .toString()
                                  .toLowerCase();
                          String brand =
                              (data['brand'] ?? "").toString().toLowerCase();
                          String category =
                              (data['category'] ?? "").toString().toLowerCase();
                          return name.contains(_searchQuery) ||
                              brand.contains(_searchQuery) ||
                              category.contains(_searchQuery);
                        }).toList();
                  }

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      var doc = docs[index];
                      var data = doc.data() as Map<String, dynamic>;
                      _loadedData[doc.id] = data;

                      String name = "";
                      String? image;
                      Widget? subtitleWidget;

                      if (widget.campaignType == CampaignType.product) {
                        name = data['productName'] ?? 'Unknown Product';
                        image = data['imageUrl'];
                        String brand = data['brand']?.toString() ?? "";
                        String category = data['category']?.toString() ?? "";
                        String price = data['price']?.toString() ?? "0";

                        subtitleWidget = RichText(
                          text: TextSpan(
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: Colors.grey.shade600,
                            ),
                            children: [
                              TextSpan(text: "₹$price | "),
                              if (brand.isNotEmpty) ...[
                                TextSpan(
                                  text: brand,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFF59E0B),
                                  ),
                                ),
                                const TextSpan(text: " | "),
                              ],
                              TextSpan(text: category),
                            ],
                          ),
                        );
                      } else if (widget.campaignType == CampaignType.service) {
                        name = data['service_name'] ?? 'Unknown Service';
                        image = data['image'] ?? data['imageUrl'];
                        subtitleWidget = Text(data['category'] ?? '');
                      } else {
                        name =
                            data['title'] ?? data['name'] ?? 'Unknown Category';
                        image = data['image'] ?? data['imageUrl'];
                        subtitleWidget = Text(data['status'] ?? 'Active');
                      }

                      bool isSelected = _selectedIds.contains(doc.id);

                      return CheckboxListTile(
                        value: isSelected,
                        onChanged: (val) {
                          setState(() {
                            if (val == true) {
                              _selectedIds.add(doc.id);
                            } else {
                              _selectedIds.remove(doc.id);
                            }
                          });
                        },
                        secondary:
                            image != null && image.isNotEmpty
                                ? ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.network(
                                    image,
                                    width: 40,
                                    height: 40,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (_, __, ___) => Container(
                                          color: Colors.grey.shade200,
                                          child: const Icon(Icons.image),
                                        ),
                                  ),
                                )
                                : Container(
                                  width: 40,
                                  height: 40,
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.image, size: 24),
                                ),
                        title: Text(
                          name,
                          style: GoogleFonts.inter(fontWeight: FontWeight.w500),
                        ),
                        subtitle: subtitleWidget,
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFF59E0B),
                  ),
                  child: Text(
                    "Cancel",
                    style: GoogleFonts.inter(fontWeight: FontWeight.w500),
                  ),
                ),
                const SizedBox(width: 16),
                TextButton(
                  onPressed: () {
                    widget.onSelectionConfirmed(_selectedIds, _loadedData);
                    Navigator.pop(context);
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: Text(
                    "Confirm (${_selectedIds.length})",
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

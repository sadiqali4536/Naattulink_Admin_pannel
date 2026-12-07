import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:swiftclean_admin/MVVM/view/pages.dart/Online%20Store/store_products.dart';
import 'package:swiftclean_admin/modules/products/product_image_service.dart';

// Assuming StoreProductModel is imported correctly.
// We'll need to import it from store_products.dart or move it to a shared models folder.

import 'product_basic_info.dart';
import 'product_category_section.dart';
import 'product_shipping_section.dart';
import 'product_specification_builder.dart';
import 'product_image_picker.dart';
import 'product_variant_builder.dart';
import 'translation_preview_dialog.dart';
import 'package:swiftclean_admin/services/admin_translation_service.dart';

class ProductFormDialog extends StatefulWidget {
  final StoreProductModel? productToEdit;
  final VoidCallback onSaved;
  final List<String> categories;

  const ProductFormDialog({
    super.key,
    this.productToEdit,
    required this.onSaved,
    required this.categories,
  });

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _productImageService = ProductImageService();

  bool _isLoading = false;

  // Basic Info
  String _productName = "";
  String _brand = "";
  String _description = "";
  String _sku = "";
  String _unit = "Piece";
  double _price = 0.0;
  double _discountPrice = 0.0;
  int _stockQuantity = 0;
  String _status = "Active";

  // Categorization
  String _category = "";
  String _subcategory = "";
  String _productType = "";

  // Shipping & Delivery
  String _deliveryType = "Paid Delivery";
  double _deliveryCharge = 0.0;
  String _paymentOption = "Cash on Delivery";
  String _returnStatus = "Return available";

  // Images
  List<String> _imageUrls = [];
  List<Map<String, dynamic>> _imageMetadata = [];
  String _coverImage = "";
  String _imageFileId = ""; // Primary cover image file ID
  String _imageProviderId = "";

  // Specifications
  Map<String, dynamic> _specifications = {};

  // Variants
  bool _hasVariants = false;
  List<String> _variantAttributes = [];
  List<dynamic> _variants = [];

  // Multilingual Translations
  Map<String, Map<String, String>> _translations = {};
  String _translationStatus = "pending";
  final _translationService = AdminTranslationService();

  @override
  void initState() {
    super.initState();
    if (widget.categories.isNotEmpty) {
      _category = widget.categories.first;
    }

    if (widget.productToEdit != null) {
      final p = widget.productToEdit!;
      _productName = p.productName;
      _brand = p.brand;
      _description = p.description;
      _sku = p.sku;
      final validUnits = ["Piece", "Kg", "Pack", "Box", "Litre"];
      _unit = validUnits.contains(p.unit) ? p.unit : "Piece";
      _price = p.price;
      _discountPrice = p.discountPrice;
      _stockQuantity = p.stockQuantity;

      final lowerStatus = p.status.toLowerCase();
      if (lowerStatus == 'active') {
        _status = 'Active';
      } else if (lowerStatus == 'inactive') {
        _status = 'Inactive';
      } else {
        _status = 'Active';
      }

      _category =
          widget.categories.contains(
                p.categoryName.isNotEmpty ? p.categoryName : p.category,
              )
              ? (p.categoryName.isNotEmpty ? p.categoryName : p.category)
              : (widget.categories.isNotEmpty
                  ? widget.categories.first
                  : p.category);
      if (_category.isEmpty) _category = p.category;

      _subcategory = p.subcategory;
      _productType = p.productTypeName;

      _deliveryCharge = p.deliveryCharge;

      _deliveryType = p.deliveryCharge > 0 ? "Paid Delivery" : "Free Shipping";

      if (p.delivery != null && p.delivery!.containsKey('paymentOption')) {
        _paymentOption = p.delivery!['paymentOption'];
      }

      _returnStatus =
          (p.returnPolicy == null || p.returnPolicy!.isEmpty)
              ? "Return available"
              : p.returnPolicy!;

      _coverImage = p.coverImage.isNotEmpty ? p.coverImage : p.imageUrl;
      _imageFileId = p.imageFileId ?? '';
      _imageProviderId = p.imageProviderId ?? '';

      _imageUrls = p.images != null ? List<String>.from(p.images!) : [];
      if (_imageUrls.isEmpty && _coverImage.isNotEmpty) {
        _imageUrls.add(_coverImage);
      }

      _imageMetadata =
          p.imageMetadata != null
              ? p.imageMetadata!
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
              : [];

      _specifications =
          p.specifications != null
              ? Map<String, dynamic>.from(p.specifications!)
              : {};

      _hasVariants = p.hasVariants;
      _variantAttributes =
          p.variantAttributes != null
              ? List<String>.from(p.variantAttributes!)
              : [];
      _variants = p.variants != null ? List<dynamic>.from(p.variants!) : [];

      if (p.translations != null) {
        final rawTr = p.translations!;
        _translations = {};
        for (var lang in ['en', 'ml', 'hi']) {
          if (rawTr[lang] is Map) {
            _translations[lang] = (rawTr[lang] as Map)
                .map((k, v) => MapEntry(k.toString(), v?.toString() ?? ''));
          }
        }
      }
      _translationStatus = p.translationStatus;
    }
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    if (_imageUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please upload at least one image.")),
      );
      return;
    }

    if (_hasVariants) {
      int allocatedStock = _variants.fold(0, (sum, v) {
        int stock = 0;
        if (v['stockQuantity'] != null) {
          stock = (v['stockQuantity'] is int)
              ? v['stockQuantity']
              : int.tryParse(v['stockQuantity'].toString()) ?? 0;
        }
        return sum + stock;
      });

      if (allocatedStock > _stockQuantity) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Allocated variant stock exceeds total available stock.")),
        );
        return;
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final primaryImageMeta =
          _imageMetadata.isNotEmpty ? _imageMetadata.first : {};
      _coverImage = _imageUrls.first;
      _imageFileId =
          primaryImageMeta['imageFileId']?.toString() ?? _imageFileId;
      _imageProviderId =
          primaryImageMeta['providerId']?.toString() ?? _imageProviderId;

      // 1. Prepare translatable fields
      final currentFields = {
        'name': _productName.trim(),
        'description': _description.trim(),
      };

      // Check which translatable fields changed when editing
      final bool isEditing = widget.productToEdit != null;
      final bool nameChanged = !isEditing || widget.productToEdit!.productName != _productName.trim();
      final bool descChanged = !isEditing || widget.productToEdit!.description != _description.trim();

      Map<String, Map<String, String>> activeTranslations = {
        'en': Map<String, String>.from(_translations['en'] ?? {}),
        'ml': Map<String, String>.from(_translations['ml'] ?? {}),
        'hi': Map<String, String>.from(_translations['hi'] ?? {}),
      };

      activeTranslations['en']!['name'] = _productName.trim();
      activeTranslations['en']!['description'] = _description.trim();

      // Only generate translations for fields that have changed or are missing
      final Map<String, String> fieldsToTranslate = {};
      if (nameChanged || (activeTranslations['ml']?['name']?.isEmpty ?? true) || (activeTranslations['hi']?['name']?.isEmpty ?? true)) {
        fieldsToTranslate['name'] = _productName.trim();
      }
      if (descChanged || (activeTranslations['ml']?['description']?.isEmpty ?? true) || (activeTranslations['hi']?['description']?.isEmpty ?? true)) {
        fieldsToTranslate['description'] = _description.trim();
      }

      TranslationStatus status = TranslationStatus.completed;

      if (fieldsToTranslate.isNotEmpty) {
        try {
          final generated = await _translationService.translateFields(
            fields: fieldsToTranslate,
            sourceLanguage: 'en',
            targetLanguages: ['en', 'ml', 'hi'],
          );

          for (var lang in ['ml', 'hi']) {
            activeTranslations[lang] ??= {};
            generated[lang]?.forEach((k, v) {
              if (v.trim().isNotEmpty) {
                activeTranslations[lang]![k] = v;
              }
            });
          }
          status = TranslationStatus.completed;
        } catch (e) {
          debugPrint("Translation error: $e");
          status = TranslationStatus.failed;
        }
      }

      setState(() {
        _isLoading = false;
      });

      // Show Translation Preview Dialog for review/manual edits before final save
      bool? confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => TranslationPreviewDialog(
          title: isEditing ? 'Review Product Translations' : 'New Product Translations',
          originalFields: currentFields,
          initialTranslations: activeTranslations,
          initialStatus: status,
          onConfirm: (finalTranslations, finalStatus) async {
            _translations = finalTranslations;
            _translationStatus = finalStatus == TranslationStatus.completed ? 'completed' : 'failed';
          },
        ),
      );

      if (confirmed != true) {
        return; // User cancelled the translation preview
      }

      setState(() {
        _isLoading = true;
      });

      final data = {
        'productName': _productName,
        'brand': _brand,
        'description': _description,
        'sku': _sku,
        'unit': _unit,
        'price': _price,
        'discountPrice': _discountPrice,
        'stockQuantity': _stockQuantity,
        'status': _status,

        // Multilingual translations map stored directly in product document
        'translations': {
          'en': {
            'name': _translations['en']?['name'] ?? _productName,
            'description': _translations['en']?['description'] ?? _description,
          },
          'ml': {
            'name': _translations['ml']?['name'] ?? _productName,
            'description': _translations['ml']?['description'] ?? _description,
          },
          'hi': {
            'name': _translations['hi']?['name'] ?? _productName,
            'description': _translations['hi']?['description'] ?? _description,
          },
        },
        'defaultLanguage': 'en',
        'translationStatus': _translationStatus,

        'category': _category,
        'categoryName': _category,
        'subcategory': _subcategory,
        'subcategoryId': _subcategory,
        'productType': _productType,
        'productTypeName': _productType,

        'deliveryCharge':
            _deliveryType == "Free Shipping" ? 0.0 : _deliveryCharge,
        'returnPolicy': _returnStatus,
        'delivery': {'paymentOption': _paymentOption},

        'imageUrl': _coverImage,
        'coverImage': _coverImage,
        'imageFileId': _imageFileId,
        'imageProviderId': _imageProviderId,
        'images': _imageUrls,
        'imageMetadata': _imageMetadata,

        'specifications': _specifications,

        'hasVariants': _hasVariants,
        'variantAttributes': _variantAttributes,
        'variants': _variants,

        'ownerId': FirebaseAuth.instance.currentUser?.uid ?? '',
        'sellerId': FirebaseAuth.instance.currentUser?.uid ?? '',
        'rating': {
          'average': 0.0,
          'breakdown': {'totalRatings': 0, 'totalReviews': 0},
        },

        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (widget.productToEdit == null) {
        data['createdAt'] = FieldValue.serverTimestamp();
        final docRef = await FirebaseFirestore.instance
            .collection("store_products")
            .add(data);

        // Trigger Automatic Push Notification
        try {
          final notificationData = {
            'title': 'New Product Available',
            'message': '$_productName has been added. Check it out!',
            'audience': 'all_users',
            'notification_channel': 'push',
            'status': 'pending',
            'created_at': FieldValue.serverTimestamp(),
            'image_url': _coverImage,
            'deep_link': '/product/${docRef.id}',
            'priority': 'High',
          };

          final notifRef = await FirebaseFirestore.instance
              .collection('notifications')
              .add(notificationData);

          final user = FirebaseAuth.instance.currentUser;
          final idToken = await user?.getIdToken();

          if (idToken != null) {
            const apiUrl =
                'http://localhost:3000/api/send-notification'; // Adjust for production
            final response = await http.post(
              Uri.parse(apiUrl),
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $idToken',
              },
              body: jsonEncode({'notificationId': notifRef.id}),
            );

            if (response.statusCode != 200) {
              debugPrint('Backend Push Error: ${response.body}');
            }
          }
        } catch (pushError) {
          debugPrint('Push notification failed: $pushError');
        }
      } else {
        await FirebaseFirestore.instance
            .collection("store_products")
            .doc(widget.productToEdit!.id)
            .update(data);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.productToEdit == null
                  ? "Product created successfully!"
                  : "Product updated successfully!",
            ),
          ),
        );
        widget.onSaved();
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error saving product: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.productToEdit != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        width: 700,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEditing ? "Edit Product" : "Create Product",
                        style: GoogleFonts.inter(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isEditing
                            ? "Update product details."
                            : "Add a new product to your online store.",
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: _isLoading ? null : () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Color(0xFF64748B),
                    ),
                    splashRadius: 24,
                  ),
                ],
              ),
            ),

            // Body
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // --- 1. Basic Information Section ---
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "1. Basic Information",
                              style: GoogleFonts.inter(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                            const SizedBox(height: 24),
                            ProductImagePicker(
                              initialImages: _imageUrls,
                              initialMetadata: _imageMetadata,
                              imageService: _productImageService,
                              onImagesChanged: (urls, metadata) {
                                _imageUrls = urls;
                                _imageMetadata = metadata;
                              },
                            ),
                            const SizedBox(height: 32),
                            ProductBasicInfo(
                              productName: _productName,
                              brand: _brand,
                              description: _description,
                              sku: _sku,
                              unit: _unit,
                              price: _price,
                              discountPrice: _discountPrice,
                              stockQuantity: _stockQuantity,
                              status: _status,
                              onNameChanged: (v) => _productName = v,
                              onBrandChanged: (v) => _brand = v,
                              onDescriptionChanged: (v) => _description = v,
                              onSkuChanged: (v) => _sku = v,
                              onUnitChanged: (v) => _unit = v,
                              onPriceChanged: (v) => _price = v,
                              onDiscountPriceChanged: (v) => _discountPrice = v,
                              onStockQuantityChanged:
                                  (v) => setState(() => _stockQuantity = v),
                              onStatusChanged: (v) => _status = v,
                            ),
                            const SizedBox(height: 32),
                            ProductCategorySection(
                              category: _category,
                              subcategory: _subcategory,
                              productType: _productType,
                              categories: widget.categories,
                              onCategoryChanged: (v) => _category = v,
                              onSubcategoryChanged: (v) => _subcategory = v,
                              onProductTypeChanged: (v) => _productType = v,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // --- 2. Specification Section ---
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "2. Specifications",
                              style: GoogleFonts.inter(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                            const SizedBox(height: 24),
                            ProductSpecificationBuilder(
                              initialSpecifications: _specifications,
                              onChanged: (specs) => _specifications = specs,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // --- 3. Variants Section ---
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "3. Variants",
                              style: GoogleFonts.inter(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                            const SizedBox(height: 24),
                            ProductVariantBuilder(
                              totalStockQuantity: _stockQuantity,
                              initialHasVariants: _hasVariants,
                              initialAttributes: _variantAttributes,
                              initialVariants: _variants,
                              onChanged: (hasVariants, attributes, variants) {
                                _hasVariants = hasVariants;
                                _variantAttributes = attributes;
                                _variants = variants;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // --- 4. Delivery and Return ---
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "4. Delivery and Return",
                              style: GoogleFonts.inter(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                            const SizedBox(height: 24),
                            ProductShippingSection(
                              deliveryType: _deliveryType,
                              deliveryCharge: _deliveryCharge,
                              paymentOption: _paymentOption,
                              returnStatus: _returnStatus,
                              onDeliveryTypeChanged:
                                  (v) => setState(() => _deliveryType = v),
                              onDeliveryChargeChanged:
                                  (v) => _deliveryCharge = v,
                              onPaymentOptionChanged:
                                  (v) => setState(() => _paymentOption = v),
                              onReturnStatusChanged:
                                  (v) => setState(() => _returnStatus = v),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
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
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isLoading ? null : () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      "Cancel",
                      style: GoogleFonts.inter(
                        color: const Color(0xFF475569),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _saveProduct,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFC107),
                      foregroundColor: const Color(0xFF1E293B),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child:
                        _isLoading
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF1E293B),
                              ),
                            )
                            : Text(
                              isEditing ? "Save Changes" : "Create Product",
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                              ),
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
}

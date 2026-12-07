import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:swiftclean_admin/MVVM/model/models/admin_model.dart';
import 'package:swiftclean_admin/MVVM/utils/rbac_session.dart';
import 'dart:typed_data';
import 'dart:async';
import 'package:swiftclean_admin/modules/services/service_image_service.dart';
import 'package:swiftclean_admin/MVVM/utils/printer_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:swiftclean_admin/services/admin_translation_service.dart';
import 'package:swiftclean_admin/services/admin_notification_service.dart';
import 'package:swiftclean_admin/core/config/api_config.dart';
import 'package:swiftclean_admin/MVVM/view/seller/widgets/product/translation_preview_dialog.dart';

class ServiceModel {
  final String id;
  final String name;
  final String category;
  final String type;
  final double originalPrice;
  final double discount;
  final double finalPrice;
  final double rating;
  final int ratingCount;
  String status;
  final String imageUrl;
  final String? imageFileId;
  final String? imageProviderId;
  final String description;
  final Map<String, dynamic>? translations;
  final String defaultLanguage;
  final String translationStatus;

  ServiceModel({
    required this.id,
    required this.name,
    required this.category,
    required this.type,
    required this.originalPrice,
    required this.discount,
    required this.finalPrice,
    required this.rating,
    required this.ratingCount,
    required this.status,
    required this.imageUrl,
    this.imageFileId,
    this.imageProviderId,
    this.description = '',
    this.translations,
    this.defaultLanguage = 'en',
    this.translationStatus = 'completed',
  });

  factory ServiceModel.fromMap(Map<String, dynamic> map, String docId) {
    return ServiceModel(
      id: docId,
      name: map['service_name'] ?? '',
      category: map['category'] ?? '',
      type: map['service_type'] ?? '',
      originalPrice:
          double.tryParse(map['original_price']?.toString() ?? '0') ?? 0.0,
      discount: double.tryParse(map['discount']?.toString() ?? '0') ?? 0.0,
      finalPrice: double.tryParse(map['price']?.toString() ?? '0') ?? 0.0,
      rating: double.tryParse(map['rating']?.toString() ?? '0') ?? 0.0,
      ratingCount: map['ratingCount'] ?? 0,
      status: map['status'] ?? 'Active',
      imageUrl: map['image'] ?? map['imageUrl'] ?? '',
      imageFileId: map['imageFileId'],
      imageProviderId: map['imageProviderId'],
      description: map['description'] ?? '',
      translations: map['translations'] as Map<String, dynamic>?,
      defaultLanguage: map['defaultLanguage'] ?? 'en',
      translationStatus: map['translationStatus'] ?? 'completed',
    );
  }
}

class Services extends StatefulWidget {
  const Services({super.key});

  @override
  State<Services> createState() => _ServicesState();
}

class _ServicesState extends State<Services> {
  final ScrollController _verticalScrollController = ScrollController();
  final ScrollController _horizontalScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  String _searchQuery = "";
  String _selectedCategory = "All Categories";
  String _selectedStatus = "All Status";
  int _currentPage = 1;
  int _itemsPerPage = 10;
  bool _isLoading = false;
  final Set<String> _updatingStatusIds = {};

  List<String> _categoryList = <String>["_"];
  StreamSubscription? _categorySubscription;
  late Stream<QuerySnapshot> _servicesStream;

  @override
  void initState() {
    super.initState();
    _servicesStream =
        FirebaseFirestore.instance.collection('services').snapshots();
    _fetchCategories();
  }

  void _fetchCategories() {
    _categorySubscription = FirebaseFirestore.instance
        .collection('categories')
        .snapshots()
        .listen((snapshot) {
          if (mounted) {
            setState(() {
              final fetchedCategories =
                  snapshot.docs
                      .map<String>(
                        (doc) =>
                            (doc.data()['title'] ?? doc.data()['name'] ?? '')
                                .toString(),
                      )
                      .where((c) => c.isNotEmpty)
                      .toList();

              if (fetchedCategories.isNotEmpty) {
                _categoryList = fetchedCategories;
              }

              if (_selectedCategory != "All Categories" &&
                  !_categoryList.contains(_selectedCategory)) {
                _selectedCategory = "All Categories";
              }
            });
          }
        });
  }

  @override
  void dispose() {
    _categorySubscription?.cancel();
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _openCreateServiceDialog() {
    if (!RbacSession().hasPermission(Modules.services, Perms.create)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Access Denied: You do not have permission to create services.",
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    String? tempCategory;
    final TextEditingController nameController = TextEditingController();
    final TextEditingController descriptionController = TextEditingController();
    final TextEditingController originalPriceController =
        TextEditingController();
    final TextEditingController discountController = TextEditingController();
    Uint8List? selectedImage;
    bool isUploading = false;

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setDialogState) => Dialog(
                  backgroundColor: const Color.fromARGB(255, 255, 255, 255),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Container(
                    width: 440,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 28,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Create New Service",
                                style: GoogleFonts.inter(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.close,
                                  size: 22,
                                  color: Color(0xFF64748B),
                                ),
                                onPressed: () => Navigator.pop(context),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Service Name",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: nameController,
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: "Enter service name",
                              hintStyle: GoogleFonts.inter(
                                color: const Color(0xFF94A3B8),
                                fontSize: 14,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFF604987),
                                  width: 0.8,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFF604987),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            style: GoogleFonts.inter(fontSize: 14),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Service Description",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: descriptionController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              hintText: "Enter service description",
                              hintStyle: GoogleFonts.inter(
                                color: const Color(0xFF94A3B8),
                                fontSize: 14,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFF604987),
                                  width: 0.8,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFF604987),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            style: GoogleFonts.inter(fontSize: 14),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Category",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: tempCategory,
                            hint: Text(
                              "Select Category",
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                            icon: const Icon(
                              Icons.arrow_drop_down,
                              color: Color(0xFF604987),
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFF604987),
                                  width: 0.8,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFF604987),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            items:
                                _categoryList
                                    .map(
                                      (cat) => DropdownMenuItem(
                                        value: cat,
                                        child: Text(cat),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                (val) =>
                                    setDialogState(() => tempCategory = val),
                          ),

                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Original Price",
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF475569),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      controller: originalPriceController,
                                      keyboardType: TextInputType.number,
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: "₹ Price",
                                        hintStyle: GoogleFonts.inter(
                                          color: const Color(0xFF94A3B8),
                                          fontSize: 14,
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: const BorderSide(
                                            color: Color(0xFF604987),
                                            width: 0.8,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: const BorderSide(
                                            color: Color(0xFF604987),
                                            width: 1.5,
                                          ),
                                        ),
                                      ),
                                      style: GoogleFonts.inter(fontSize: 14),
                                      onChanged: (_) => setDialogState(() {}),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Discount (%)",
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF475569),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      controller: discountController,
                                      keyboardType: TextInputType.number,
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: "% Discount",
                                        hintStyle: GoogleFonts.inter(
                                          color: const Color(0xFF94A3B8),
                                          fontSize: 14,
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: const BorderSide(
                                            color: Color(0xFF604987),
                                            width: 0.8,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: const BorderSide(
                                            color: Color(0xFF604987),
                                            width: 1.5,
                                          ),
                                        ),
                                      ),
                                      style: GoogleFonts.inter(fontSize: 14),
                                      onChanged: (_) => setDialogState(() {}),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Builder(
                            builder: (_) {
                              final double original =
                                  double.tryParse(
                                    originalPriceController.text,
                                  ) ??
                                  0.0;
                              final double discount =
                                  double.tryParse(discountController.text) ??
                                  0.0;
                              final double finalPrice =
                                  original - (original * discount / 100.0);
                              return Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  "Calculated Final Price: ₹${finalPrice.toStringAsFixed(0)}",
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Service Image",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () async {
                                    FilePickerResult? result = await FilePicker
                                        .platform
                                        .pickFiles(
                                          type: FileType.image,
                                          withData: true,
                                        );
                                    if (result != null) {
                                      setDialogState(() {
                                        selectedImage =
                                            result.files.first.bytes;
                                      });
                                    }
                                  },
                                  child: Container(
                                    height: 130,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      color: Colors.white,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFECFDF5),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.cloud_upload_outlined,
                                            color: Color(0xFF047857),
                                            size: 24,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          "Upload image",
                                          style: GoogleFonts.inter(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF1E293B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Container(
                                  height: 130,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    color: Colors.white,
                                  ),
                                  child:
                                      selectedImage != null
                                          ? Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: Image.memory(
                                                  selectedImage!,
                                                  fit: BoxFit.cover,
                                                ),
                                              ),
                                              Positioned(
                                                top: 6,
                                                right: 6,
                                                child: GestureDetector(
                                                  onTap:
                                                      () => setDialogState(
                                                        () =>
                                                            selectedImage =
                                                                null,
                                                      ),
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(6),
                                                    decoration:
                                                        const BoxDecoration(
                                                          color: Colors.white,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                    child: const Icon(
                                                      Icons.close,
                                                      color: Colors.red,
                                                      size: 16,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          )
                                          : Center(
                                            child: Text(
                                              "No image selected",
                                              style: GoogleFonts.inter(
                                                fontSize: 13,
                                                color: const Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                style: TextButton.styleFrom(
                                  backgroundColor: const Color(0xFFF4F0F7),
                                  foregroundColor: const Color(0xFF334155),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                ),
                                child: Text(
                                  "Cancel",
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              ElevatedButton(
                                onPressed:
                                    isUploading
                                        ? null
                                        : () async {
                                          if (nameController.text.isEmpty ||
                                              tempCategory == null ||
                                              originalPriceController
                                                  .text
                                                  .isEmpty ||
                                              selectedImage == null) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  "Please fill in all required fields and select an image.",
                                                ),
                                              ),
                                            );
                                            return;
                                          }

                                          setDialogState(() {
                                            isUploading = true;
                                          });

                                          try {
                                            final String fileName =
                                                'service_${DateTime.now().millisecondsSinceEpoch}.jpg';
                                            final service =
                                                ServiceImageService();
                                            final result = await service
                                                .uploadServiceImage(
                                                  imageBytes: selectedImage!,
                                                  fileName: fileName,
                                                );

                                            final String uploadedImageUrl =
                                                result.imageUrl;
                                            final String uploadedImageFileId =
                                                result.imageFileId;
                                            final String
                                            uploadedImageProviderId =
                                                result.providerId;

                                            final double original =
                                                double.tryParse(
                                                  originalPriceController.text,
                                                ) ??
                                                0.0;
                                            final double discount =
                                                double.tryParse(
                                                  discountController.text,
                                                ) ??
                                                0.0;
                                            final double finalPrice =
                                                original -
                                                (original * discount / 100.0);

                                            // Multilingual automatic translation
                                            final currentFields = {
                                              'name':
                                                  nameController.text.trim(),
                                              'description':
                                                  descriptionController.text
                                                      .trim(),
                                            };

                                            final translationService =
                                                AdminTranslationService();
                                            Map<String, Map<String, String>>
                                            initialTranslations = {
                                              'en': {
                                                'name':
                                                    nameController.text.trim(),
                                                'description':
                                                    descriptionController.text
                                                        .trim(),
                                              },
                                              'ml': {
                                                'name':
                                                    nameController.text.trim(),
                                                'description':
                                                    descriptionController.text
                                                        .trim(),
                                              },
                                              'hi': {
                                                'name':
                                                    nameController.text.trim(),
                                                'description':
                                                    descriptionController.text
                                                        .trim(),
                                              },
                                            };
                                            TranslationStatus trStatus =
                                                TranslationStatus.completed;

                                            try {
                                              final trResult =
                                                  await translationService
                                                      .translateFields(
                                                        fields: currentFields,
                                                        sourceLanguage: 'en',
                                                        targetLanguages: [
                                                          'en',
                                                          'ml',
                                                          'hi',
                                                        ],
                                                      );
                                              for (var lang in [
                                                'en',
                                                'ml',
                                                'hi',
                                              ]) {
                                                if (trResult.containsKey(
                                                  lang,
                                                )) {
                                                  initialTranslations[lang] =
                                                      trResult[lang]!;
                                                }
                                              }
                                            } catch (e) {
                                              debugPrint(
                                                'Service translation failed: $e',
                                              );
                                              trStatus =
                                                  TranslationStatus.failed;
                                            }

                                            setDialogState(() {
                                              isUploading = false;
                                            });

                                            Map<String, Map<String, String>>
                                            finalTranslations =
                                                initialTranslations;
                                            String finalStatusStr =
                                                trStatus ==
                                                        TranslationStatus
                                                            .completed
                                                    ? 'completed'
                                                    : 'failed';

                                            final bool?
                                            confirmed = await showDialog<bool>(
                                              context: context,
                                              barrierDismissible: false,
                                              builder:
                                                  (
                                                    ctx,
                                                  ) => TranslationPreviewDialog(
                                                    title:
                                                        'New Service Translations',
                                                    originalFields:
                                                        currentFields,
                                                    initialTranslations:
                                                        initialTranslations,
                                                    initialStatus: trStatus,
                                                    onConfirm: (
                                                      reviewedTranslations,
                                                      reviewedStatus,
                                                    ) async {
                                                      finalTranslations =
                                                          reviewedTranslations;
                                                      finalStatusStr =
                                                          reviewedStatus ==
                                                                  TranslationStatus
                                                                      .completed
                                                              ? 'completed'
                                                              : 'failed';
                                                    },
                                                  ),
                                            );

                                            if (confirmed != true) {
                                              return;
                                            }

                                            setDialogState(() {
                                              isUploading = true;
                                            });

                                            final docRef =
                                                FirebaseFirestore.instance
                                                    .collection('services')
                                                    .doc();
                                            await docRef.set({
                                              'service_name':
                                                  nameController.text,
                                              'description':
                                                  descriptionController.text,
                                              'translations': {
                                                'en': {
                                                  'name':
                                                      finalTranslations['en']?['name'] ??
                                                      nameController.text,
                                                  'description':
                                                      finalTranslations['en']?['description'] ??
                                                      descriptionController
                                                          .text,
                                                },
                                                'ml': {
                                                  'name':
                                                      finalTranslations['ml']?['name'] ??
                                                      nameController.text,
                                                  'description':
                                                      finalTranslations['ml']?['description'] ??
                                                      descriptionController
                                                          .text,
                                                },
                                                'hi': {
                                                  'name':
                                                      finalTranslations['hi']?['name'] ??
                                                      nameController.text,
                                                  'description':
                                                      finalTranslations['hi']?['description'] ??
                                                      descriptionController
                                                          .text,
                                                },
                                              },
                                              'defaultLanguage': 'en',
                                              'translationStatus':
                                                  finalStatusStr,
                                              'category': tempCategory,
                                              'discount': discount
                                                  .toStringAsFixed(0),
                                              'price': finalPrice
                                                  .toStringAsFixed(0),
                                              'original_price': original
                                                  .toStringAsFixed(0),
                                              'image': uploadedImageUrl,
                                              'imageFileId':
                                                  uploadedImageFileId,
                                              'imageProviderId':
                                                  uploadedImageProviderId,
                                              'serviceId': docRef.id,
                                              'createAt':
                                                  FieldValue.serverTimestamp(),
                                              'rating': 5.0,
                                            });

                                            // Trigger Automatic Push Notification
                                            await AdminNotificationService()
                                                .sendNotification(
                                                  title:
                                                      'New Service Available',
                                                  message:
                                                      '${nameController.text} is now available. Check it out!',
                                                  audience: 'all_users',
                                                  imageUrl: uploadedImageUrl,
                                                  deepLink:
                                                      '/service/${docRef.id}',
                                                  sourceModule: 'Services',
                                                  triggerEvent:
                                                      'service_created',
                                                  eventKey:
                                                      'service_created_${docRef.id}',
                                                  priority: 'High',
                                                );

                                            if (context.mounted) {
                                              Navigator.pop(context);
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    "New service created successfully!",
                                                  ),
                                                ),
                                              );
                                            }
                                          } catch (e) {
                                            if (context.mounted) {
                                              setDialogState(() {
                                                isUploading = false;
                                              });
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text("Error: $e"),
                                                ),
                                              );
                                            }
                                          }
                                        },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF047857),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 14,
                                  ),
                                ),
                                child:
                                    isUploading
                                        ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2.5,
                                          ),
                                        )
                                        : Text(
                                          "Save Service",
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ),
    );
  }

  void _openEditServiceDialog(ServiceModel service) {
    if (!RbacSession().hasPermission(Modules.services, Perms.edit)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Access Denied: You do not have permission to edit services.",
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    String? tempCategory =
        _categoryList.contains(service.category) ? service.category : null;
    if (tempCategory == null &&
        service.category.isNotEmpty &&
        service.category != "Uncategorized") {
      tempCategory = _categoryList.isNotEmpty ? _categoryList.first : null;
    }

    final TextEditingController nameController = TextEditingController(
      text: service.name,
    );
    final TextEditingController descriptionController = TextEditingController(
      text: service.description,
    );
    final TextEditingController originalPriceController = TextEditingController(
      text: service.originalPrice.toStringAsFixed(0),
    );
    final TextEditingController discountController = TextEditingController(
      text: service.discount.toStringAsFixed(0),
    );
    Uint8List? selectedImage;
    bool isUploading = false;

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setDialogState) => Dialog(
                  backgroundColor: const Color.fromARGB(255, 255, 255, 255),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Container(
                    width: 440,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 28,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Edit Service",
                                style: GoogleFonts.inter(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.close,
                                  size: 22,
                                  color: Color(0xFF64748B),
                                ),
                                onPressed: () => Navigator.pop(context),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Service Name",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: nameController,
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: "Enter service name",
                              hintStyle: GoogleFonts.inter(
                                color: const Color(0xFF94A3B8),
                                fontSize: 14,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFF604987),
                                  width: 0.8,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFF604987),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            style: GoogleFonts.inter(fontSize: 14),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Service Description",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: descriptionController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              hintText: "Enter service description",
                              hintStyle: GoogleFonts.inter(
                                color: const Color(0xFF94A3B8),
                                fontSize: 14,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFF604987),
                                  width: 0.8,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFF604987),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            style: GoogleFonts.inter(fontSize: 14),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Category",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: tempCategory,
                            hint: Text(
                              "Select Category",
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                            icon: const Icon(
                              Icons.arrow_drop_down,
                              color: Color(0xFF604987),
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFF604987),
                                  width: 0.8,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFF604987),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            items:
                                _categoryList.map((String category) {
                                  return DropdownMenuItem<String>(
                                    value: category,
                                    child: Text(
                                      category,
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        color: const Color(0xFF334155),
                                      ),
                                    ),
                                  );
                                }).toList(),
                            onChanged: (String? newValue) {
                              setDialogState(() {
                                tempCategory = newValue;
                              });
                            },
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Original Price (₹)",
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF475569),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      controller: originalPriceController,
                                      keyboardType: TextInputType.number,
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: "0",
                                        hintStyle: GoogleFonts.inter(
                                          color: const Color(0xFF94A3B8),
                                          fontSize: 14,
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: const BorderSide(
                                            color: Color(0xFF604987),
                                            width: 0.8,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: const BorderSide(
                                            color: Color(0xFF604987),
                                            width: 1.5,
                                          ),
                                        ),
                                      ),
                                      style: GoogleFonts.inter(fontSize: 14),
                                      onChanged: (v) => setDialogState(() {}),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Discount (%)",
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF475569),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      controller: discountController,
                                      keyboardType: TextInputType.number,
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: "0",
                                        hintStyle: GoogleFonts.inter(
                                          color: const Color(0xFF94A3B8),
                                          fontSize: 14,
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: const BorderSide(
                                            color: Color(0xFF604987),
                                            width: 0.8,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: const BorderSide(
                                            color: Color(0xFF604987),
                                            width: 1.5,
                                          ),
                                        ),
                                      ),
                                      style: GoogleFonts.inter(fontSize: 14),
                                      onChanged: (v) => setDialogState(() {}),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Builder(
                            builder: (context) {
                              final original =
                                  double.tryParse(
                                    originalPriceController.text,
                                  ) ??
                                  0.0;
                              final discount =
                                  double.tryParse(discountController.text) ??
                                  0.0;
                              final finalPrice =
                                  original - (original * discount / 100.0);
                              return Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 16,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  "Calculated Final Price: ₹${finalPrice.toStringAsFixed(0)}",
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Service Image",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () async {
                                    FilePickerResult? result = await FilePicker
                                        .platform
                                        .pickFiles(
                                          type: FileType.image,
                                          withData: true,
                                        );
                                    if (result != null) {
                                      setDialogState(() {
                                        selectedImage =
                                            result.files.first.bytes;
                                      });
                                    }
                                  },
                                  child: Container(
                                    height: 130,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      color: Colors.white,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFECFDF5),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.cloud_upload_outlined,
                                            color: Color(0xFF047857),
                                            size: 24,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          "Upload new image",
                                          style: GoogleFonts.inter(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF1E293B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Container(
                                  height: 130,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    color: Colors.white,
                                  ),
                                  child:
                                      selectedImage != null
                                          ? Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: Image.memory(
                                                  selectedImage!,
                                                  fit: BoxFit.cover,
                                                ),
                                              ),
                                              Positioned(
                                                top: 6,
                                                right: 6,
                                                child: GestureDetector(
                                                  onTap:
                                                      () => setDialogState(
                                                        () =>
                                                            selectedImage =
                                                                null,
                                                      ),
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(6),
                                                    decoration:
                                                        const BoxDecoration(
                                                          color: Colors.white,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                    child: const Icon(
                                                      Icons.close,
                                                      color: Colors.red,
                                                      size: 16,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          )
                                          : (service.imageUrl.isNotEmpty
                                              ? Stack(
                                                fit: StackFit.expand,
                                                children: [
                                                  ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10,
                                                        ),
                                                    child: Image.network(
                                                      service.imageUrl,
                                                      fit: BoxFit.cover,
                                                    ),
                                                  ),
                                                ],
                                              )
                                              : Center(
                                                child: Text(
                                                  "No image",
                                                  style: GoogleFonts.inter(
                                                    fontSize: 13,
                                                    color: const Color(
                                                      0xFF94A3B8,
                                                    ),
                                                  ),
                                                ),
                                              )),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                style: TextButton.styleFrom(
                                  backgroundColor: const Color(0xFFF4F0F7),
                                  foregroundColor: const Color(0xFF334155),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                ),
                                child: Text(
                                  "Cancel",
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              ElevatedButton(
                                onPressed:
                                    isUploading
                                        ? null
                                        : () async {
                                          if (nameController.text.isEmpty ||
                                              tempCategory == null ||
                                              originalPriceController
                                                  .text
                                                  .isEmpty) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  "Please fill in all required fields.",
                                                ),
                                              ),
                                            );
                                            return;
                                          }

                                          setDialogState(() {
                                            isUploading = true;
                                          });

                                          try {
                                            String finalImageUrl =
                                                service.imageUrl;
                                            String? finalImageFileId =
                                                service.imageFileId;
                                            String? finalImageProviderId =
                                                service.imageProviderId;

                                            if (selectedImage != null) {
                                              final String fileName =
                                                  'service_${DateTime.now().millisecondsSinceEpoch}.jpg';
                                              final imgService =
                                                  ServiceImageService();
                                              final result = await imgService
                                                  .replaceServiceImage(
                                                    oldImageFileId:
                                                        finalImageFileId,
                                                    oldProviderId:
                                                        finalImageProviderId,
                                                    imageBytes: selectedImage!,
                                                    fileName: fileName,
                                                  );
                                              finalImageUrl = result.imageUrl;
                                              finalImageFileId =
                                                  result.imageFileId;
                                              finalImageProviderId =
                                                  result.providerId;
                                            }

                                            final double original =
                                                double.tryParse(
                                                  originalPriceController.text,
                                                ) ??
                                                0.0;
                                            final double discount =
                                                double.tryParse(
                                                  discountController.text,
                                                ) ??
                                                0.0;
                                            final double finalPrice =
                                                original -
                                                (original * discount / 100.0);

                                            // Check which translatable fields changed
                                            final bool nameChanged =
                                                service.name !=
                                                nameController.text.trim();
                                            final bool descChanged =
                                                service.description !=
                                                descriptionController.text
                                                    .trim();

                                            Map<String, Map<String, String>>
                                            activeTranslations = {};
                                            if (service.translations != null) {
                                              for (var lang in [
                                                'en',
                                                'ml',
                                                'hi',
                                              ]) {
                                                if (service.translations![lang]
                                                    is Map) {
                                                  activeTranslations[lang] =
                                                      (service.translations![lang]
                                                              as Map)
                                                          .map(
                                                            (k, v) => MapEntry(
                                                              k.toString(),
                                                              v?.toString() ??
                                                                  '',
                                                            ),
                                                          );
                                                }
                                              }
                                            }
                                            activeTranslations['en'] ??= {};
                                            activeTranslations['ml'] ??= {};
                                            activeTranslations['hi'] ??= {};

                                            activeTranslations['en']!['name'] =
                                                nameController.text.trim();
                                            activeTranslations['en']!['description'] =
                                                descriptionController.text
                                                    .trim();

                                            final Map<String, String>
                                            fieldsToTranslate = {};
                                            if (nameChanged ||
                                                (activeTranslations['ml']?['name']
                                                        ?.isEmpty ??
                                                    true) ||
                                                (activeTranslations['hi']?['name']
                                                        ?.isEmpty ??
                                                    true)) {
                                              fieldsToTranslate['name'] =
                                                  nameController.text.trim();
                                            }
                                            if (descChanged ||
                                                (activeTranslations['ml']?['description']
                                                        ?.isEmpty ??
                                                    true) ||
                                                (activeTranslations['hi']?['description']
                                                        ?.isEmpty ??
                                                    true)) {
                                              fieldsToTranslate['description'] =
                                                  descriptionController.text
                                                      .trim();
                                            }

                                            TranslationStatus trStatus =
                                                TranslationStatus.completed;

                                            if (fieldsToTranslate.isNotEmpty) {
                                              try {
                                                final translationService =
                                                    AdminTranslationService();
                                                final generated =
                                                    await translationService
                                                        .translateFields(
                                                          fields:
                                                              fieldsToTranslate,
                                                          sourceLanguage: 'en',
                                                          targetLanguages: [
                                                            'en',
                                                            'ml',
                                                            'hi',
                                                          ],
                                                        );
                                                for (var lang in ['ml', 'hi']) {
                                                  generated[lang]?.forEach((
                                                    k,
                                                    v,
                                                  ) {
                                                    if (v.trim().isNotEmpty) {
                                                      activeTranslations[lang]![k] =
                                                          v;
                                                    }
                                                  });
                                                }
                                              } catch (e) {
                                                debugPrint(
                                                  "Edit service translation error: $e",
                                                );
                                                trStatus =
                                                    TranslationStatus.failed;
                                              }
                                            }

                                            setDialogState(() {
                                              isUploading = false;
                                            });

                                            Map<String, Map<String, String>>
                                            finalTranslations =
                                                activeTranslations;
                                            String finalStatusStr =
                                                trStatus ==
                                                        TranslationStatus
                                                            .completed
                                                    ? 'completed'
                                                    : 'failed';

                                            final bool?
                                            confirmed = await showDialog<bool>(
                                              context: context,
                                              barrierDismissible: false,
                                              builder:
                                                  (
                                                    ctx,
                                                  ) => TranslationPreviewDialog(
                                                    title:
                                                        'Edit Service Translations',
                                                    originalFields: {
                                                      'name':
                                                          nameController.text
                                                              .trim(),
                                                      'description':
                                                          descriptionController
                                                              .text
                                                              .trim(),
                                                    },
                                                    initialTranslations:
                                                        activeTranslations,
                                                    initialStatus: trStatus,
                                                    onConfirm: (
                                                      reviewedTranslations,
                                                      reviewedStatus,
                                                    ) async {
                                                      finalTranslations =
                                                          reviewedTranslations;
                                                      finalStatusStr =
                                                          reviewedStatus ==
                                                                  TranslationStatus
                                                                      .completed
                                                              ? 'completed'
                                                              : 'failed';
                                                    },
                                                  ),
                                            );

                                            if (confirmed != true) {
                                              return;
                                            }

                                            setDialogState(() {
                                              isUploading = true;
                                            });

                                            final docRef = FirebaseFirestore
                                                .instance
                                                .collection('services')
                                                .doc(service.id);

                                            Map<String, dynamic> updateData = {
                                              'service_name':
                                                  nameController.text,
                                              'description':
                                                  descriptionController.text,
                                              'translations': {
                                                'en': {
                                                  'name':
                                                      finalTranslations['en']?['name'] ??
                                                      nameController.text,
                                                  'description':
                                                      finalTranslations['en']?['description'] ??
                                                      descriptionController
                                                          .text,
                                                },
                                                'ml': {
                                                  'name':
                                                      finalTranslations['ml']?['name'] ??
                                                      nameController.text,
                                                  'description':
                                                      finalTranslations['ml']?['description'] ??
                                                      descriptionController
                                                          .text,
                                                },
                                                'hi': {
                                                  'name':
                                                      finalTranslations['hi']?['name'] ??
                                                      nameController.text,
                                                  'description':
                                                      finalTranslations['hi']?['description'] ??
                                                      descriptionController
                                                          .text,
                                                },
                                              },
                                              'defaultLanguage': 'en',
                                              'translationStatus':
                                                  finalStatusStr,
                                              'category': tempCategory,
                                              'discount': discount
                                                  .toStringAsFixed(0),
                                              'price': finalPrice
                                                  .toStringAsFixed(0),
                                              'original_price': original
                                                  .toStringAsFixed(0),
                                              'updatedAt':
                                                  FieldValue.serverTimestamp(),
                                            };

                                            if (selectedImage != null) {
                                              updateData['image'] =
                                                  finalImageUrl;
                                              updateData['imageFileId'] =
                                                  finalImageFileId;
                                              updateData['imageProviderId'] =
                                                  finalImageProviderId;
                                            }

                                            await docRef.update(updateData);

                                            if (context.mounted) {
                                              Navigator.pop(context);
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    "Service updated successfully!",
                                                  ),
                                                ),
                                              );
                                            }
                                          } catch (e) {
                                            if (context.mounted) {
                                              setDialogState(() {
                                                isUploading = false;
                                              });
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text("Error: $e"),
                                                ),
                                              );
                                            }
                                          }
                                        },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF047857),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 14,
                                  ),
                                ),
                                child:
                                    isUploading
                                        ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2.5,
                                          ),
                                        )
                                        : Text(
                                          "Update Service",
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        StreamBuilder<QuerySnapshot>(
          stream: _servicesStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(
                  color: const Color(0xFFFFC107),
                ),
              );
            }

            if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            }

            final List<ServiceModel> fetchedServices =
                snapshot.data?.docs.map((doc) {
                  return ServiceModel.fromMap(
                    doc.data() as Map<String, dynamic>,
                    doc.id,
                  );
                }).toList() ??
                [];

            return LayoutBuilder(
              builder: (context, constraints) {
                final double width = constraints.maxWidth;
                final bool isSmall = width < 950;

                final filteredList =
                    fetchedServices.where((srv) {
                      final matchesSearch =
                          srv.name.toLowerCase().contains(
                            _searchQuery.toLowerCase(),
                          ) ||
                          srv.id.toLowerCase().contains(
                            _searchQuery.toLowerCase(),
                          );
                      final matchesCategory =
                          _selectedCategory == "All Categories" ||
                          srv.category == _selectedCategory;
                      final matchesStatus =
                          _selectedStatus == "All Status" ||
                          srv.status == _selectedStatus;

                      return matchesSearch && matchesCategory && matchesStatus;
                    }).toList();

                return Scrollbar(
                  controller: _verticalScrollController,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _verticalScrollController,
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeaderAndBreadcrumbs(),
                        const SizedBox(height: 24),
                        _buildStatsGrid(isSmall, fetchedServices),
                        const SizedBox(height: 24),
                        _buildFiltersCard(isSmall, filteredList),
                        const SizedBox(height: 20),
                        _buildTableCard(
                          filteredList,
                          width,
                          fetchedServices.length,
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
        if (_isLoading)
          Container(
            color: Colors.black.withValues(alpha: 0.1),
            child: const Center(
              child: CircularProgressIndicator(color: const Color(0xFFFFC107)),
            ),
          ),
      ],
    );
  }

  Widget _buildHeaderAndBreadcrumbs() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Services",
              style: GoogleFonts.inter(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  "Dashboard",
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 14,
                  color: Color(0xFF94A3B8),
                ),
                Text(
                  "Services",
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 14,
                  color: Color(0xFF94A3B8),
                ),
                Text(
                  "All Services",
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: const Color(0xFF0F172A),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
        if (RbacSession().hasPermission(Modules.services, Perms.create))
          ElevatedButton.icon(
            onPressed: _openCreateServiceDialog,
            icon: const Icon(Icons.add, size: 16),
            label: Text(
              "Add New Service",
              style: GoogleFonts.inter(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF047857),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildStatsGrid(bool isSmall, List<ServiceModel> services) {
    int crossAxisCount = 4;
    if (isSmall) {
      crossAxisCount = 2;
    }

    int totalServices = services.length;
    int activeServices = services.where((s) => s.status == "Active").length;
    int inactiveServices = services.where((s) => s.status == "Inactive").length;
    int popularServices = services.where((s) => s.rating >= 4.0).length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double itemWidth =
            (constraints.maxWidth - (crossAxisCount - 1) * 16) / crossAxisCount;
        const double itemHeight = 115;
        final double aspectRatio = itemWidth / itemHeight;

        final cards = [
          _buildStatsCard(
            title: "Total Services",
            value: totalServices.toString(),
            subtitle: "All registered services",
            icon: Icons.grid_view_rounded,
            color: const Color(0xFF3B82F6),
            bgColor: const Color(0xFFEFF6FF),
          ),
          _buildStatsCard(
            title: "Active Services",
            value: activeServices.toString(),
            subtitle: "Currently active",
            icon: Icons.local_offer_outlined,
            color: const Color(0xFF10B981),
            bgColor: const Color(0xFFECFDF5),
          ),
          _buildStatsCard(
            title: "Inactive Services",
            value: inactiveServices.toString(),
            subtitle: "Temporarily inactive",
            icon: Icons.pause_circle_outline_rounded,
            color: const Color(0xFFF59E0B),
            bgColor: const Color(0xFFFEF3C7),
          ),
          _buildStatsCard(
            title: "Popular Services",
            value: popularServices.toString(),
            subtitle: "High rated services",
            icon: Icons.star_border_rounded,
            color: const Color(0xFF8B5CF6),
            bgColor: const Color(0xFFF5F3FF),
          ),
        ];

        return GridView.count(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: aspectRatio,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: cards,
        );
      },
    );
  }

  Widget _buildStatsCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            spreadRadius: 0,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: const Color(0xFF94A3B8),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersCard(bool isSmall, List<ServiceModel> filteredList) {
    final searchField = SizedBox(
      width: isSmall ? double.infinity : 260,
      height: 38,
      child: TextFormField(
        controller: _searchController,
        focusNode: _searchFocusNode,
        onChanged: (val) => setState(() => _searchQuery = val),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          fillColor: Colors.white,
          filled: true,
          hintText: "Search by service name or category...",
          hintStyle: GoogleFonts.inter(
            color: const Color(0xFF94A3B8),
            fontSize: 12,
          ),
          suffixIcon: const Icon(
            CupertinoIcons.search,
            color: Color(0xFF94A3B8),
            size: 16,
          ),
          border: OutlineInputBorder(
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(8),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        style: GoogleFonts.inter(color: const Color(0xFF1E293B), fontSize: 12),
      ),
    );

    final categoryDropdown = SizedBox(
      width: isSmall ? double.infinity : 150,
      height: 38,
      child: DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: _selectedCategory,
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          fillColor: Colors.white,
          filled: true,
          border: OutlineInputBorder(
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(8),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        style: GoogleFonts.inter(color: const Color(0xFF1E293B), fontSize: 12),
        items:
            <String>["All Categories", ..._categoryList]
                .map(
                  (cat) => DropdownMenuItem(
                    value: cat,
                    child: Text(
                      cat,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
        onChanged: (val) => setState(() => _selectedCategory = val!),
      ),
    );

    final statusDropdown = SizedBox(
      width: isSmall ? double.infinity : 140,
      height: 38,
      child: DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: _selectedStatus,
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          fillColor: Colors.white,
          filled: true,
          border: OutlineInputBorder(
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(8),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        style: GoogleFonts.inter(color: const Color(0xFF1E293B), fontSize: 12),
        items:
            ["All Status", "Active", "Inactive"]
                .map(
                  (status) => DropdownMenuItem(
                    value: status,
                    child: Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
        onChanged: (val) => setState(() => _selectedStatus = val!),
      ),
    );

    final exportButton = ElevatedButton.icon(
      onPressed: () => _exportToPdf(filteredList),
      icon: const Icon(Icons.download_rounded, size: 14),
      label: Text(
        "Export",
        style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF475569),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
    );

    if (isSmall) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          searchField,
          const SizedBox(height: 12),
          categoryDropdown,
          const SizedBox(height: 12),
          statusDropdown,
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (RbacSession().hasPermission(Modules.services, 'export'))
                exportButton,
            ],
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          searchField,
          const SizedBox(width: 12),
          categoryDropdown,
          const SizedBox(width: 12),
          statusDropdown,
          const Spacer(),
          if (RbacSession().hasPermission(Modules.services, 'export'))
            exportButton,
        ],
      ),
    );
  }

  Widget _buildTableCard(
    List<ServiceModel> services,
    double screenWidth,
    int totalServices,
  ) {
    final int totalFiltered = services.length;
    final int totalPages =
        totalFiltered == 0 ? 1 : (totalFiltered / _itemsPerPage).ceil();
    final int safeCurrentPage = _currentPage.clamp(1, totalPages);
    final int startIndex = (safeCurrentPage - 1) * _itemsPerPage;
    final int endIndex =
        (startIndex + _itemsPerPage) > totalFiltered
            ? totalFiltered
            : (startIndex + _itemsPerPage);
    final List<ServiceModel> pagedServices =
        totalFiltered == 0 ? [] : services.sublist(startIndex, endIndex);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Scrollbar(
            controller: _horizontalScrollController,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _horizontalScrollController,
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: MaterialStateProperty.all(Colors.grey.shade50),
                headingTextStyle: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E293B),
                  fontSize: 14,
                ),
                dataRowMaxHeight: 80,
                dataRowMinHeight: 70,
                columnSpacing: 24,
                horizontalMargin: 24,
                dividerThickness: 1,
                columns: const [
                  DataColumn(label: SizedBox(width: 36, child: Text("No."))),
                  DataColumn(
                    label: SizedBox(width: 200, child: Text("Service")),
                  ),
                  DataColumn(
                    label: SizedBox(width: 100, child: Text("Category")),
                  ),
                  DataColumn(
                    label: SizedBox(width: 110, child: Text("Original Price")),
                  ),
                  DataColumn(
                    label: SizedBox(width: 80, child: Text("Discount")),
                  ),
                  DataColumn(
                    label: SizedBox(width: 90, child: Text("Final Price")),
                  ),
                  DataColumn(label: SizedBox(width: 90, child: Text("Rating"))),
                  DataColumn(label: SizedBox(width: 90, child: Text("Status"))),
                  DataColumn(
                    label: SizedBox(width: 100, child: Text("Actions")),
                  ),
                ],
                rows:
                    pagedServices.asMap().entries.map((entry) {
                      final index = startIndex + entry.key;
                      final srv = entry.value;
                      return DataRow(
                        cells: [
                          // No.
                          DataCell(
                            Text(
                              "${index + 1}",
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF475569),
                              ),
                            ),
                          ),
                          DataCell(
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (srv.imageUrl.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        right: 12.0,
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          srv.imageUrl,
                                          width: 48,
                                          height: 48,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  Container(
                                                    width: 48,
                                                    height: 48,
                                                    color: Colors.grey.shade200,
                                                    child: const Icon(
                                                      Icons.image_not_supported,
                                                      size: 20,
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                        ),
                                      ),
                                    )
                                  else
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        right: 12.0,
                                      ),
                                      child: Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade200,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.image,
                                          size: 20,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        srv.name,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFF1E293B),
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        srv.id,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 12,
                                          color: Colors.grey.shade500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          DataCell(_buildCategoryBadge(srv.category)),
                          DataCell(
                            Text(
                              "₹${srv.originalPrice.toStringAsFixed(0)}",
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF475569),
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              srv.discount > 0
                                  ? "${srv.discount.toStringAsFixed(0)}%"
                                  : "0%",
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF10B981),
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              "₹${srv.finalPrice.toStringAsFixed(0)}",
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          DataCell(
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    srv.rating.toString(),
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF1E293B),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.star_rounded,
                                    color: Color(0xFFF59E0B),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    "(${srv.ratingCount})",
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          DataCell(_buildStatusBadge(srv.status)),
                          DataCell(
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildActionButton(
                                    Icons.edit_outlined,
                                    Colors.blue,
                                    () => _openEditServiceDialog(srv),
                                    'edit',
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 36,
                                    height: 24,
                                    child:
                                        _updatingStatusIds.contains(srv.id)
                                            ? const Padding(
                                              padding: EdgeInsets.all(4.0),
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                            : FittedBox(
                                              fit: BoxFit.fill,
                                              child: CupertinoSwitch(
                                                value: srv.status == "Active",
                                                activeColor: const Color(
                                                  0xFF10B981,
                                                ),
                                                onChanged: (val) async {
                                                  final requiredPerm =
                                                      val
                                                          ? 'enable_service'
                                                          : 'disable_service';
                                                  if (!RbacSession()
                                                      .hasPermission(
                                                        Modules.services,
                                                        requiredPerm,
                                                      )) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          "You don't have permission to ${val ? 'enable' : 'disable'} services.",
                                                        ),
                                                        backgroundColor:
                                                            Colors.red,
                                                      ),
                                                    );
                                                    return;
                                                  }
                                                  final newStatus =
                                                      val
                                                          ? "Active"
                                                          : "Inactive";
                                                  setState(() {
                                                    _updatingStatusIds.add(
                                                      srv.id,
                                                    );
                                                  });
                                                  try {
                                                    await FirebaseFirestore
                                                        .instance
                                                        .collection('services')
                                                        .doc(srv.id)
                                                        .update({
                                                          'status': newStatus,
                                                        });
                                                  } catch (e) {
                                                    // Revert on error or show message
                                                  } finally {
                                                    if (mounted) {
                                                      setState(() {
                                                        _updatingStatusIds
                                                            .remove(srv.id);
                                                      });
                                                    }
                                                  }
                                                },
                                              ),
                                            ),
                                  ),
                                  const SizedBox(width: 8),
                                  _buildActionButton(
                                    Icons.delete_outline_rounded,
                                    Colors.red,
                                    () {
                                      _showDeleteConfirmationDialog(srv);
                                    },
                                    'delete',
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _buildTableFooter(
              totalFiltered,
              safeCurrentPage,
              totalPages,
              startIndex,
              endIndex,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCell(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF475569),
        ),
      ),
    );
  }

  Widget _buildCategoryBadge(String cat) {
    Color color;
    Color bgColor;

    switch (cat) {
      case "Vehicle":
        color = const Color(0xFF3B82F6);
        bgColor = const Color(0xFFEFF6FF);
        break;
      case "Home":
        color = const Color(0xFFF59E0B);
        bgColor = const Color(0xFFFEF3C7);
        break;
      case "Pet":
      default:
        color = const Color(0xFF8B5CF6);
        bgColor = const Color(0xFFF5F3FF);
        break;
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          cat,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    Color bgColor;

    switch (status) {
      case "Active":
        color = const Color(0xFF10B981);
        bgColor = const Color(0xFFECFDF5);
        break;
      case "Inactive":
        color = const Color(0xFFF59E0B);
        bgColor = const Color(0xFFFEF3C7);
        break;
      default:
        color = const Color(0xFFEF4444);
        bgColor = const Color(0xFFFEF2F2);
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Text(
              status,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
    IconData icon,
    Color color,
    VoidCallback onTap, [
    String? permissionAction,
  ]) {
    if (permissionAction != null &&
        !RbacSession().hasPermission(Modules.services, permissionAction)) {
      return const SizedBox.shrink();
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Icon(icon, size: 14, color: color),
      ),
    );
  }

  Widget _buildTableFooter(
    int totalFiltered,
    int currentPage,
    int totalPages,
    int startIndex,
    int endIndex,
  ) {
    final List<int> visiblePages = [];
    if (totalPages <= 7) {
      for (int i = 1; i <= totalPages; i++) {
        visiblePages.add(i);
      }
    } else {
      visiblePages.add(1);
      int start = (currentPage - 1).clamp(2, totalPages - 3);
      int end = (currentPage + 1).clamp(4, totalPages - 1);
      if (start > 2) visiblePages.add(-1);
      for (int i = start; i <= end; i++) {
        visiblePages.add(i);
      }
      if (end < totalPages - 1) visiblePages.add(-1);
      visiblePages.add(totalPages);
    }

    final String showingText =
        totalFiltered == 0
            ? "Showing 0 to 0 of 0 services"
            : "Showing ${startIndex + 1} to $endIndex of $totalFiltered services";

    return Row(
      children: [
        Text(
          showingText,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: const Color(0xFF64748B),
          ),
        ),
        const Spacer(),
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left_rounded, size: 18),
              onPressed:
                  currentPage > 1
                      ? () => setState(() => _currentPage = currentPage - 1)
                      : null,
            ),
            ...visiblePages.map((page) {
              if (page == -1) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    "...",
                    style: GoogleFonts.inter(color: const Color(0xFF94A3B8)),
                  ),
                );
              }
              final bool isSelected = page == currentPage;
              return InkWell(
                onTap: () => setState(() => _currentPage = page),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  width: 28,
                  height: 28,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color:
                        isSelected
                            ? const Color(0xFF10B981)
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Center(
                    child: Text(
                      page.toString(),
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                        color:
                            isSelected ? Colors.white : const Color(0xFF475569),
                      ),
                    ),
                  ),
                ),
              );
            }),
            IconButton(
              icon: const Icon(Icons.chevron_right_rounded, size: 18),
              onPressed:
                  currentPage < totalPages
                      ? () => setState(() => _currentPage = currentPage + 1)
                      : null,
            ),
          ],
        ),
        const SizedBox(width: 16),
        SizedBox(
          width: 115,
          height: 32,
          child: DropdownButtonFormField<int>(
            isExpanded: true,
            initialValue: _itemsPerPage,
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 4,
              ),
              fillColor: Colors.white,
              filled: true,
              border: OutlineInputBorder(
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                borderRadius: BorderRadius.circular(6),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            style: GoogleFonts.inter(
              color: const Color(0xFF1E293B),
              fontSize: 11,
            ),
            items: const [
              DropdownMenuItem(value: 10, child: Text("10 / page")),
              DropdownMenuItem(value: 20, child: Text("20 / page")),
              DropdownMenuItem(value: 25, child: Text("25 / page")),
              DropdownMenuItem(value: 50, child: Text("50 / page")),
            ],
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _itemsPerPage = val;
                  _currentPage = 1;
                });
              }
            },
          ),
        ),
      ],
    );
  }

  void _showDeleteConfirmationDialog(ServiceModel srv) {
    if (!RbacSession().hasPermission(Modules.services, Perms.delete)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Access Denied: You do not have permission to delete services.",
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(
              "Delete Service",
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
            ),
            content: Text(
              "Are you sure you want to delete ${srv.name}? This action cannot be undone.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  "Cancel",
                  style: GoogleFonts.inter(color: const Color(0xFF64748B)),
                ),
              ),
              TextButton(
                onPressed: () async {
                  try {
                    // Delete image from ImageKit if exists
                    if (srv.imageFileId != null &&
                        srv.imageFileId!.isNotEmpty) {
                      try {
                        final imgService = ServiceImageService();
                        await imgService.deleteServiceImage(
                          srv.imageFileId!,
                          srv.imageProviderId ?? '',
                        );
                      } catch (e) {
                        // Ignore image deletion errors to still allow firestore deletion
                        print("Error deleting image from ImageKit: $e");
                      }
                    }

                    // Delete from Firestore
                    await FirebaseFirestore.instance
                        .collection('services')
                        .doc(srv.id)
                        .delete();
                  } catch (e) {
                    // Ignored fallback
                  }
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Service deleted successfully."),
                      ),
                    );
                  }
                },
                child: Text(
                  "Delete",
                  style: GoogleFonts.inter(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
    );
  }

  Future<void> _exportToPdf(List<ServiceModel> filteredList) async {
    if (!RbacSession().hasPermission(Modules.services, 'export')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Access Denied: You do not have permission to export services.",
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Preparing export... Please wait.")),
    );
    try {
      printServicesList(filteredList);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error exporting: $e")));
      }
    }
  }
}

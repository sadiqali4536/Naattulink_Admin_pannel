import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:swiftclean_admin/MVVM/model/models/admin_model.dart';
import 'package:swiftclean_admin/MVVM/utils/rbac_session.dart';
import 'package:swiftclean_admin/MVVM/view/pages.dart/Online%20Store/store_products.dart';

class StoreProductAdsPage extends StatefulWidget {
  const StoreProductAdsPage({super.key});

  @override
  State<StoreProductAdsPage> createState() => _StoreProductAdsPageState();
}

class _StoreProductAdsPageState extends State<StoreProductAdsPage> {
  final ScrollController _verticalScrollController = ScrollController();
  final ScrollController _horizontalScrollController = ScrollController();

  String _searchQuery = "";
  final _session = RbacSession();
  late Stream<QuerySnapshot> _adsStream;

  @override
  void initState() {
    super.initState();
    _adsStream =
        FirebaseFirestore.instance.collection("store_product_ads").snapshots();
  }

  bool _can(String action) {
    return _session.hasPermission(Modules.storeProducts, action);
  }

  @override
  void dispose() {
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  void _showCreateAdDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _StoreProductAdDialog(),
    );
  }

  void _showEditAdDialog(DocumentSnapshot adDoc) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _StoreProductAdDialog(adDoc: adDoc),
    );
  }

  Future<void> _deleteAd(String adId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(
              "Delete Product Ad",
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
            ),
            content: const Text(
              "Are you sure you want to delete this ad? This action cannot be undone.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text(
                  "Delete",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
    );

    if (confirm == true) {
      try {
        await FirebaseFirestore.instance
            .collection("store_product_ads")
            .doc(adId)
            .delete();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Ad deleted successfully")),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Error: $e")));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final bool isSmall = width < 950;

        return Scrollbar(
          controller: _verticalScrollController,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _verticalScrollController,
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 24),
                _buildAdsTableCard(isSmall, width),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Product Ads",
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
                  "Online Store",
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
                  "Product Ads",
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
        if (_can(Perms.create))
          ElevatedButton.icon(
            onPressed: _showCreateAdDialog,
            icon: const Icon(Icons.add, size: 16),
            label: Text(
              "Create Ad",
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

  Widget _buildAdsTableCard(bool isSmall, double screenWidth) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: isSmall ? double.infinity : 280,
              height: 38,
              child: TextFormField(
                onChanged:
                    (val) => setState(() => _searchQuery = val.toLowerCase()),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  fillColor: Colors.white,
                  filled: true,
                  hintText: "Search ad title...",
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
                style: GoogleFonts.inter(
                  color: const Color(0xFF1E293B),
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          StreamBuilder<QuerySnapshot>(
            stream: _adsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: CircularProgressIndicator(color: Color(0xFFFFC107)),
                  ),
                );
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      "No product ads found",
                      style: GoogleFonts.inter(color: const Color(0xFF64748B)),
                    ),
                  ),
                );
              }

              final docs =
                  snapshot.data!.docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final title =
                        (data['title'] ?? '').toString().toLowerCase();
                    final brand =
                        (data['brandLabel'] ?? '').toString().toLowerCase();
                    return title.contains(_searchQuery) ||
                        brand.contains(_searchQuery);
                  }).toList();

              docs.sort((a, b) {
                final dataA = a.data() as Map<String, dynamic>;
                final dataB = b.data() as Map<String, dynamic>;
                final priorityA = dataA['priority'] as int? ?? 1;
                final priorityB = dataB['priority'] as int? ?? 1;
                if (priorityA != priorityB) {
                  return priorityA.compareTo(priorityB);
                }
                final createdAtA = dataA['createdAt'] as Timestamp?;
                final createdAtB = dataB['createdAt'] as Timestamp?;
                if (createdAtA != null && createdAtB != null) {
                  return createdAtB.compareTo(createdAtA); // descending
                }
                return 0;
              });

              return LayoutBuilder(
                builder: (context, constraints) {
                  return Scrollbar(
                    controller: _horizontalScrollController,
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      controller: _horizontalScrollController,
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth:
                              constraints.maxWidth > 800
                                  ? constraints.maxWidth
                                  : 800,
                        ),
                        child: DataTable(
                          dataRowMaxHeight: 90,
                          dataRowMinHeight: 60,
                          headingRowColor: MaterialStateProperty.all(
                            const Color(0xFFF8FAFC),
                          ),
                          columns: [
                            DataColumn(
                              label: _buildHeaderCell("Image & Product"),
                            ),
                            DataColumn(label: _buildHeaderCell("Ad Content")),
                            DataColumn(label: _buildHeaderCell("Priority")),
                            DataColumn(label: _buildHeaderCell("Schedule")),
                            DataColumn(label: _buildHeaderCell("Status")),
                            DataColumn(label: _buildHeaderCell("Actions")),
                          ],
                          rows:
                              docs.map((doc) {
                                final data = doc.data() as Map<String, dynamic>;
                                final productId = data['productId'] ?? '';
                                return DataRow(
                                  cells: [
                                    DataCell(
                                      _buildProductPreviewCell(productId),
                                    ),
                                    DataCell(
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          if ((data['brandLabel'] ?? '')
                                              .isNotEmpty)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE2E8F0),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                data['brandLabel'],
                                                style: GoogleFonts.inter(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  color: const Color(
                                                    0xFF475569,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          const SizedBox(height: 4),
                                          Text(
                                            data['title'] ?? '',
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: const Color(0xFF0F172A),
                                            ),
                                          ),
                                          if ((data['subtitle'] ?? '')
                                              .isNotEmpty)
                                            Text(
                                              data['subtitle'],
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                color: const Color(0xFF64748B),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        (data['priority'] ?? 0).toString(),
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          color: const Color(0xFF1E293B),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            "Start: ${_formatDate(data['startDate'])}",
                                            style: GoogleFonts.inter(
                                              fontSize: 12,
                                              color: const Color(0xFF64748B),
                                            ),
                                          ),
                                          Text(
                                            "End: ${_formatDate(data['endDate'])}",
                                            style: GoogleFonts.inter(
                                              fontSize: 12,
                                              color: const Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    DataCell(
                                      _buildStatusBadge(
                                        data['isActive'] == true,
                                      ),
                                    ),
                                    DataCell(
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (_can(Perms.edit))
                                            IconButton(
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                                size: 20,
                                                color: Colors.blue,
                                              ),
                                              onPressed:
                                                  () => _showEditAdDialog(doc),
                                            ),
                                          if (_can(Perms.delete))
                                            IconButton(
                                              icon: const Icon(
                                                Icons.delete_outline,
                                                size: 20,
                                                color: Colors.red,
                                              ),
                                              onPressed:
                                                  () => _deleteAd(doc.id),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return "Always";
    if (timestamp is Timestamp) {
      return DateFormat('dd MMM yyyy').format(timestamp.toDate());
    }
    return "Invalid";
  }

  Widget _buildHeaderCell(String label) {
    return Text(
      label,
      style: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF475569),
      ),
    );
  }

  Widget _buildStatusBadge(bool isActive) {
    final Color color =
        isActive ? const Color(0xFF10B981) : const Color(0xFFF59E0B);
    final Color bgColor =
        isActive ? const Color(0xFFECFDF5) : const Color(0xFFFEF3C7);

    return Container(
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
            isActive ? "Active" : "Inactive",
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductPreviewCell(String productId) {
    if (productId.isEmpty) return const Text("-");

    return FutureBuilder<DocumentSnapshot>(
      future:
          FirebaseFirestore.instance
              .collection('store_products')
              .doc(productId)
              .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return Text(
            "Product unavailable",
            style: GoogleFonts.inter(fontSize: 12, color: Colors.red),
          );
        }

        final prod = StoreProductModel.fromFirestore(snapshot.data!);
        final imageUrl =
            prod.coverImage.isNotEmpty ? prod.coverImage : prod.imageUrl;

        return Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                image:
                    imageUrl.isNotEmpty
                        ? DecorationImage(
                          image: NetworkImage(imageUrl),
                          fit: BoxFit.cover,
                        )
                        : null,
              ),
              child:
                  imageUrl.isEmpty
                      ? const Icon(
                        Icons.inventory_2_outlined,
                        color: Color(0xFF94A3B8),
                        size: 16,
                      )
                      : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                prod.productName,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StoreProductAdDialog extends StatefulWidget {
  final DocumentSnapshot? adDoc;
  const _StoreProductAdDialog({this.adDoc});

  @override
  State<_StoreProductAdDialog> createState() => _StoreProductAdDialogState();
}

class _StoreProductAdDialogState extends State<_StoreProductAdDialog> {
  final _formKey = GlobalKey<FormState>();

  StoreProductModel? _selectedProduct;
  final TextEditingController _brandController = TextEditingController();
  final List<String> _titleTemplates = [
    'Flat {discountPercent}% Off',
    'Save {discountPercent}% Today',
    'Get {discountPercent}% Off',
    'Enjoy {discountPercent}% Discount',
    'Grab {discountPercent}% Off',
    'Special {discountPercent}% Off',
    'Mega Deal – {discountPercent}% Off',
    'Limited Time – {discountPercent}% Off',
    'Best Deal – Save {discountPercent}%',
    'Exclusive Offer – {discountPercent}% Off',
  ];

  final List<String> _subtitleTemplates = [
    'Shop now and save {discountPercent}% on selected products',
    'Enjoy amazing savings with {discountPercent}% off',
    'Discover great products at {discountPercent}% off',
    'Limited-time savings of {discountPercent}% on selected items',
    'Get more for less with {discountPercent}% savings',
    'Your favorite products are now {discountPercent}% off',
    'Don\'t miss these special savings of {discountPercent}%',
    'Upgrade your shopping with {discountPercent}% off',
    'Save big today with {discountPercent}% off selected products',
    'Special deals are waiting for you – save {discountPercent}% today',
  ];

  String _selectedTitleTemplate = 'Flat {discountPercent}% Off';
  String _selectedSubtitleTemplate =
      'Shop now and save {discountPercent}% on selected products';

  int _discountPercent = 0;
  final TextEditingController _discountController = TextEditingController(
    text: "0",
  );

  String _generateText(String template) {
    return template.replaceAll(
      '{discountPercent}',
      _discountPercent.toString(),
    );
  }

  final TextEditingController _priorityController = TextEditingController(
    text: "1",
  );

  bool _isActive = true;
  DateTime? _startDate;
  DateTime? _endDate;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.adDoc != null) {
      final data = widget.adDoc!.data() as Map<String, dynamic>;
      _brandController.text = data['brandLabel'] ?? '';

      _selectedTitleTemplate = data['titleTemplate'] ?? _titleTemplates.first;
      _selectedSubtitleTemplate =
          data['subtitleTemplate'] ?? _subtitleTemplates.first;

      _discountPercent = data['discountPercent'] ?? 0;
      _discountController.text = _discountPercent.toString();
      _priorityController.text = (data['priority'] ?? 1).toString();
      _isActive = data['isActive'] ?? true;
      if (data['startDate'] != null)
        _startDate = (data['startDate'] as Timestamp).toDate();
      if (data['endDate'] != null)
        _endDate = (data['endDate'] as Timestamp).toDate();

      final String pid = data['productId'] ?? '';
      if (pid.isNotEmpty) {
        FirebaseFirestore.instance
            .collection('store_products')
            .doc(pid)
            .get()
            .then((doc) {
              if (doc.exists && mounted) {
                setState(() {
                  _selectedProduct = StoreProductModel.fromFirestore(doc);
                });
              }
            });
      }
    }
  }

  Future<void> _saveAd() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedProduct == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please select a product")));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final data = {
        'productId': _selectedProduct!.id,
        'brandLabel': _brandController.text.trim(),
        'titleTemplate': _selectedTitleTemplate,
        'title': _generateText(_selectedTitleTemplate),
        'subtitleTemplate': _selectedSubtitleTemplate,
        'subtitle': _generateText(_selectedSubtitleTemplate),
        'discountPercent': _discountPercent,
        'isActive': _isActive,
        'priority': int.tryParse(_priorityController.text) ?? 1,
        'startDate':
            _startDate != null ? Timestamp.fromDate(_startDate!) : null,
        'endDate': _endDate != null ? Timestamp.fromDate(_endDate!) : null,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (widget.adDoc == null) {
        data['createdAt'] = FieldValue.serverTimestamp();

        // Check for duplicates
        final existingQuery =
            await FirebaseFirestore.instance
                .collection("store_product_ads")
                .where("productId", isEqualTo: _selectedProduct!.id)
                .where("isActive", isEqualTo: true)
                .limit(1)
                .get();

        if (existingQuery.docs.isNotEmpty) {
          if (!mounted) return;
          final bool? proceed = await showDialog<bool>(
            context: context,
            builder:
                (ctx) => AlertDialog(
                  backgroundColor: Colors.white,
                  surfaceTintColor: Colors.white,
                  title: Text(
                    "Warning",
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  content: const Text(
                    "This product already has an active advertisement. Do you still want to continue?",
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF64748B),
                      ),
                      child: const Text("Cancel"),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text("Proceed"),
                    ),
                  ],
                ),
          );
          if (proceed != true) {
            setState(() => _isLoading = false);
            return;
          }
        }

        await FirebaseFirestore.instance
            .collection("store_product_ads")
            .add(data);
      } else {
        await FirebaseFirestore.instance
            .collection("store_product_ads")
            .doc(widget.adDoc!.id)
            .update(data);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Ad saved successfully")));
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _selectProduct() async {
    final selected = await showDialog<StoreProductModel>(
      context: context,
      builder: (context) => const _ProductSearchDialog(),
    );
    if (selected != null && mounted) {
      setState(() {
        _selectedProduct = selected;
        if (selected.brand.trim().isNotEmpty) {
          _brandController.text = selected.brand;
        }

        if (selected.price > 0 &&
            selected.discountPrice > 0 &&
            selected.price > selected.discountPrice) {
          _discountPercent =
              ((selected.price - selected.discountPrice) / selected.price * 100)
                  .round();
          _discountController.text = _discountPercent.toString();
        }
      });
    }
  }

  Future<void> _selectDate(bool isStart) async {
    final current = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFEAB308),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black87,
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        if (isStart)
          _startDate = picked;
        else
          _endDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 600,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.adDoc == null
                        ? "Create Product Ad"
                        : "Edit Product Ad",
                    style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Product Selection
                      Text(
                        "Target Product *",
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: _selectProduct,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                            borderRadius: BorderRadius.circular(8),
                            color: const Color(0xFFF8FAFC),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child:
                                    _selectedProduct == null
                                        ? Text(
                                          "Click to select a product...",
                                          style: GoogleFonts.inter(
                                            color: const Color(0xFF94A3B8),
                                          ),
                                        )
                                        : _buildProductPreview(
                                          _selectedProduct!,
                                        ),
                              ),
                              const Icon(
                                Icons.search,
                                color: Color(0xFF64748B),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_selectedProduct == null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            "Product is required",
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: Colors.red,
                            ),
                          ),
                        ),

                      const SizedBox(height: 20),
                      Text(
                        "Brand / Label",
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _brandController,
                        decoration: _inputDecoration("e.g. MIVI"),
                      ),

                      const SizedBox(height: 20),
                      Text(
                        "Discount Percent",
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _discountController,
                        keyboardType: TextInputType.number,
                        decoration: _inputDecoration("e.g. 60"),
                        onChanged: (val) {
                          setState(() {
                            _discountPercent = int.tryParse(val) ?? 0;
                          });
                        },
                      ),

                      const SizedBox(height: 20),
                      Text(
                        "Ad Title *",
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _selectedTitleTemplate,
                        isExpanded: true,
                        decoration: _inputDecoration("Select Ad Title"),
                        items:
                            _titleTemplates.map((String template) {
                              return DropdownMenuItem<String>(
                                value: template,
                                child: Text(_generateText(template)),
                              );
                            }).toList(),
                        onChanged: (String? newValue) {
                          if (newValue != null) {
                            setState(() {
                              _selectedTitleTemplate = newValue;
                            });
                          }
                        },
                      ),

                      const SizedBox(height: 20),
                      Text(
                        "Subtitle *",
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _selectedSubtitleTemplate,
                        isExpanded: true,
                        decoration: _inputDecoration("Select Ad Subtitle"),
                        items:
                            _subtitleTemplates.map((String template) {
                              return DropdownMenuItem<String>(
                                value: template,
                                child: Text(_generateText(template)),
                              );
                            }).toList(),
                        onChanged: (String? newValue) {
                          if (newValue != null) {
                            setState(() {
                              _selectedSubtitleTemplate = newValue;
                            });
                          }
                        },
                      ),

                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Priority",
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _priorityController,
                                  keyboardType: TextInputType.number,
                                  decoration: _inputDecoration("1"),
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
                                  "Status",
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  height: 48,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: const Color(0xFFCBD5E1),
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: SwitchListTile(
                                    title: Text(
                                      _isActive ? "Active" : "Inactive",
                                      style: GoogleFonts.inter(fontSize: 14),
                                    ),
                                    value: _isActive,
                                    onChanged:
                                        (val) =>
                                            setState(() => _isActive = val),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Start Date (Optional)",
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                InkWell(
                                  onTap: () => _selectDate(true),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: const Color(0xFFCBD5E1),
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _startDate == null
                                              ? "Select Start Date"
                                              : DateFormat(
                                                'dd MMM yyyy',
                                              ).format(_startDate!),
                                          style: GoogleFonts.inter(
                                            color:
                                                _startDate == null
                                                    ? const Color(0xFF94A3B8)
                                                    : const Color(0xFF1E293B),
                                          ),
                                        ),
                                        if (_startDate != null)
                                          GestureDetector(
                                            onTap:
                                                () => setState(
                                                  () => _startDate = null,
                                                ),
                                            child: const Icon(
                                              Icons.clear,
                                              size: 16,
                                            ),
                                          )
                                        else
                                          const Icon(
                                            Icons.calendar_today,
                                            size: 16,
                                            color: Color(0xFF64748B),
                                          ),
                                      ],
                                    ),
                                  ),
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
                                  "End Date (Optional)",
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                InkWell(
                                  onTap: () => _selectDate(false),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: const Color(0xFFCBD5E1),
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _endDate == null
                                              ? "Select End Date"
                                              : DateFormat(
                                                'dd MMM yyyy',
                                              ).format(_endDate!),
                                          style: GoogleFonts.inter(
                                            color:
                                                _endDate == null
                                                    ? const Color(0xFF94A3B8)
                                                    : const Color(0xFF1E293B),
                                          ),
                                        ),
                                        if (_endDate != null)
                                          GestureDetector(
                                            onTap:
                                                () => setState(
                                                  () => _endDate = null,
                                                ),
                                            child: const Icon(
                                              Icons.clear,
                                              size: 16,
                                            ),
                                          )
                                        else
                                          const Icon(
                                            Icons.calendar_today,
                                            size: 16,
                                            color: Color(0xFF64748B),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isLoading ? null : () => Navigator.pop(context),
                    child: Text(
                      "Cancel",
                      style: GoogleFonts.inter(color: const Color(0xFF64748B)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _saveAd,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF047857),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child:
                        _isLoading
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                            : Text(
                              "Save Ad",
                              style: GoogleFonts.inter(
                                color: Colors.white,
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
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8)),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        borderRadius: BorderRadius.circular(8),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        borderRadius: BorderRadius.circular(8),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFF047857), width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _buildProductPreview(StoreProductModel prod) {
    final imageUrl =
        prod.coverImage.isNotEmpty ? prod.coverImage : prod.imageUrl;
    return Row(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: const Color(0xFFE2E8F0),
            borderRadius: BorderRadius.circular(6),
            image:
                imageUrl.isNotEmpty
                    ? DecorationImage(
                      image: NetworkImage(imageUrl),
                      fit: BoxFit.cover,
                    )
                    : null,
          ),
          child:
              imageUrl.isEmpty
                  ? const Icon(
                    Icons.inventory_2_outlined,
                    color: Color(0xFF94A3B8),
                  )
                  : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                prod.productName,
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                prod.brand.isNotEmpty ? prod.brand : "No Brand",
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "₹${prod.price}",
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: const Color(0xFF10B981),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProductSearchDialog extends StatefulWidget {
  const _ProductSearchDialog();

  @override
  State<_ProductSearchDialog> createState() => _ProductSearchDialogState();
}

class _ProductSearchDialogState extends State<_ProductSearchDialog> {
  String _searchQuery = "";

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 500,
        height: 600,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Select Product",
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              onChanged:
                  (val) => setState(() => _searchQuery = val.toLowerCase()),
              decoration: InputDecoration(
                hintText: "Search products...",
                prefixIcon: const Icon(CupertinoIcons.search),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream:
                    FirebaseFirestore.instance
                        .collection("store_products")
                        .orderBy("createdAt", descending: true)
                        .limit(50)
                        .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(child: Text("No products found"));
                  }

                  final docs =
                      snapshot.data!.docs.where((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final name =
                            (data['productName'] ?? '')
                                .toString()
                                .toLowerCase();
                        final brand =
                            (data['brand'] ?? '').toString().toLowerCase();
                        return name.contains(_searchQuery) ||
                            brand.contains(_searchQuery);
                      }).toList();

                  return ListView.separated(
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final prod = StoreProductModel.fromFirestore(docs[index]);
                      final imageUrl =
                          prod.coverImage.isNotEmpty
                              ? prod.coverImage
                              : prod.imageUrl;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 8,
                        ),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(6),
                            image:
                                imageUrl.isNotEmpty
                                    ? DecorationImage(
                                      image: NetworkImage(imageUrl),
                                      fit: BoxFit.cover,
                                    )
                                    : null,
                          ),
                          child:
                              imageUrl.isEmpty
                                  ? const Icon(
                                    Icons.image,
                                    color: Color(0xFF94A3B8),
                                  )
                                  : null,
                        ),
                        title: Text(
                          prod.productName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          prod.brand,
                          style: GoogleFonts.inter(fontSize: 12),
                        ),
                        trailing: Text(
                          "₹${prod.price}",
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF10B981),
                          ),
                        ),
                        onTap: () => Navigator.pop(context, prod),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

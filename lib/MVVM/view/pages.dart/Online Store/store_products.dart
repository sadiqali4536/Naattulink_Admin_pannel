import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:swiftclean_admin/MVVM/model/models/admin_model.dart';
import 'package:swiftclean_admin/MVVM/utils/rbac_session.dart';
import 'package:swiftclean_admin/modules/products/product_image_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../seller/widgets/product/product_form_dialog.dart';

class StoreProductModel {
  final String id;
  final String productName;
  final String category;
  final String description;
  final double price;
  final double discountPrice;
  final int stockQuantity;
  final String sku;
  final String unit;
  final String imageUrl;
  final String? imageFileId;
  final String? imageProviderId;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // NEW FIELDS
  final String brand;
  final String categoryId;
  final String categoryName;
  final String subcategory;
  final String subcategoryId;
  final String subcategoryName;
  final String coverImage;
  final Map<String, dynamic>? delivery;
  final double deliveryCharge;
  final String dimensions;
  final String estimatedDeliveryTime;
  final String? returnPolicy;
  final double? weight;
  final bool hasVariants;
  final List<dynamic>? imageMetadata;
  final List<dynamic>? images;
  final String ownerId;
  final String sellerId;
  final String? storeId;
  final String productTypeId;
  final String productTypeName;
  final Map<String, dynamic>? rating;
  final Map<String, dynamic>? specifications;
  final List<dynamic>? variantAttributes;
  final List<dynamic>? variants;
  final Map<String, dynamic>? translations;
  final String defaultLanguage;
  final String translationStatus;

  StoreProductModel({
    required this.id,
    required this.productName,
    required this.category,
    required this.description,
    required this.price,
    required this.discountPrice,
    required this.stockQuantity,
    required this.sku,
    required this.unit,
    required this.imageUrl,
    this.imageFileId,
    this.imageProviderId,
    required this.status,
    this.createdAt,
    this.updatedAt,
    this.brand = '',
    this.categoryId = '',
    this.categoryName = '',
    this.subcategory = '',
    this.subcategoryId = '',
    this.subcategoryName = '',
    this.coverImage = '',
    this.delivery,
    this.deliveryCharge = 0.0,
    this.dimensions = '',
    this.estimatedDeliveryTime = '',
    this.returnPolicy,
    this.weight,
    this.hasVariants = false,
    this.imageMetadata,
    this.images,
    this.ownerId = '',
    this.sellerId = '',
    this.storeId,
    this.productTypeId = '',
    this.productTypeName = '',
    this.rating,
    this.specifications,
    this.variantAttributes,
    this.variants,
    this.translations,
    this.defaultLanguage = 'en',
    this.translationStatus = 'completed',
  });

  factory StoreProductModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StoreProductModel(
      id: doc.id,
      productName: data['productName'] ?? '',
      category: data['category'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] ?? 0.0).toDouble(),
      discountPrice: (data['discountPrice'] ?? 0.0).toDouble(),
      stockQuantity: data['stockQuantity'] ?? 0,
      sku: data['sku'] ?? '',
      unit: data['unit'] ?? 'Piece',
      imageUrl: data['imageUrl'] ?? '',
      imageFileId: data['imageFileId'] as String?,
      imageProviderId: data['imageProviderId'] as String?,
      status: data['status'] ?? 'Active',
      createdAt:
          data['createdAt'] != null
              ? (data['createdAt'] as Timestamp).toDate()
              : null,
      updatedAt:
          data['updatedAt'] != null
              ? (data['updatedAt'] as Timestamp).toDate()
              : null,
      brand: data['brand'] ?? '',
      categoryId: data['categoryId'] ?? '',
      categoryName: data['categoryName'] ?? '',
      subcategory: data['subcategory'] ?? '',
      subcategoryId: data['subcategoryId'] ?? '',
      subcategoryName: data['subcategoryName'] ?? '',
      coverImage: data['coverImage'] ?? '',
      delivery: data['delivery'] as Map<String, dynamic>?,
      deliveryCharge: (data['deliveryCharge'] ?? 0.0).toDouble(),
      dimensions: data['dimensions'] ?? '',
      estimatedDeliveryTime: data['estimatedDeliveryTime'] ?? '',
      returnPolicy: data['returnPolicy'] as String?,
      weight:
          data['weight'] != null ? (data['weight'] as num).toDouble() : null,
      hasVariants: data['hasVariants'] ?? false,
      imageMetadata: data['imageMetadata'] as List<dynamic>?,
      images: data['images'] as List<dynamic>?,
      ownerId: data['ownerId'] ?? '',
      sellerId: data['sellerId'] ?? '',
      storeId: data['storeId'] as String?,
      productTypeId: data['productTypeId'] ?? '',
      productTypeName: data['productTypeName'] ?? '',
      rating: data['rating'] as Map<String, dynamic>?,
      specifications: data['specifications'] as Map<String, dynamic>?,
      variantAttributes: data['variantAttributes'] as List<dynamic>?,
      variants: data['variants'] as List<dynamic>?,
      translations: data['translations'] as Map<String, dynamic>?,
      defaultLanguage: data['defaultLanguage'] ?? 'en',
      translationStatus: data['translationStatus'] ?? 'completed',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'productName': productName,
      'category': category,
      'description': description,
      'price': price,
      'discountPrice': discountPrice,
      'stockQuantity': stockQuantity,
      'sku': sku,
      'unit': unit,
      'imageUrl': imageUrl,
      if (imageFileId != null && imageFileId!.isNotEmpty)
        'imageFileId': imageFileId,
      if (imageProviderId != null && imageProviderId!.isNotEmpty)
        'imageProviderId': imageProviderId,
      'status': status,
      'createdAt':
          createdAt != null
              ? Timestamp.fromDate(createdAt!)
              : FieldValue.serverTimestamp(),
      'updatedAt':
          updatedAt != null
              ? Timestamp.fromDate(updatedAt!)
              : FieldValue.serverTimestamp(),
      'brand': brand,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'subcategory': subcategory,
      'subcategoryId': subcategoryId,
      'subcategoryName': subcategoryName,
      'coverImage': coverImage,
      if (delivery != null) 'delivery': delivery,
      'deliveryCharge': deliveryCharge,
      'dimensions': dimensions,
      'estimatedDeliveryTime': estimatedDeliveryTime,
      if (returnPolicy != null) 'returnPolicy': returnPolicy,
      if (weight != null) 'weight': weight,
      'hasVariants': hasVariants,
      if (imageMetadata != null) 'imageMetadata': imageMetadata,
      if (images != null) 'images': images,
      'ownerId': ownerId,
      'sellerId': sellerId,
      if (storeId != null) 'storeId': storeId,
      'productTypeId': productTypeId,
      'productTypeName': productTypeName,
      if (rating != null) 'rating': rating,
      if (specifications != null) 'specifications': specifications,
      if (variantAttributes != null) 'variantAttributes': variantAttributes,
      if (variants != null) 'variants': variants,
    };
  }
}

class StoreProductsPage extends StatefulWidget {
  const StoreProductsPage({super.key});

  @override
  State<StoreProductsPage> createState() => _StoreProductsPageState();
}

class _StoreProductsPageState extends State<StoreProductsPage> {
  String _searchQuery = "";
  String _selectedCategory = "All Categories";
  String _selectedStatus = "All Status";

  int _pageSize = 10;
  int _currentPage = 1;
  List<DocumentSnapshot> _pageCursors = [];
  DocumentSnapshot? _lastDocument;
  bool _hasNextPage = true;

  final ScrollController _verticalScrollController = ScrollController();
  final ScrollController _horizontalScrollController = ScrollController();
  final _productImageService = ProductImageService();

  List<StoreProductModel> _products = [];
  List<String> _categories = [];
  bool _isLoading = true;

  int _statTotalProducts = 0;
  int _statActiveProducts = 0;
  int _statOutOfStock = 0;
  int _statLowStock = 0;

  Timer? _searchDebounce;
  final TextEditingController _searchController = TextEditingController();
  final _session = RbacSession();

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _fetchProducts();
    _fetchStats();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    if (_searchDebounce?.isActive ?? false) _searchDebounce!.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
      setState(() {
        _searchQuery = val;
        _currentPage = 1;
        _pageCursors.clear();
      });
      _fetchProducts();
    });
  }

  void _onFilterChanged() {
    setState(() {
      _currentPage = 1;
      _pageCursors.clear();
    });
    _fetchProducts();
  }

  Future<void> _fetchStats() async {
    try {
      final db = FirebaseFirestore.instance;
      final totalQuery = await db.collection("store_products").count().get();
      final activeQuery =
          await db
              .collection("store_products")
              .where("status", isEqualTo: "Active")
              .count()
              .get();
      final oosQuery =
          await db
              .collection("store_products")
              .where("stockQuantity", isLessThanOrEqualTo: 0)
              .count()
              .get();
      final lowStockQuery =
          await db
              .collection("store_products")
              .where("stockQuantity", isGreaterThan: 0)
              .where("stockQuantity", isLessThanOrEqualTo: 5)
              .count()
              .get();

      if (mounted) {
        setState(() {
          _statTotalProducts = totalQuery.count ?? 0;
          _statActiveProducts = activeQuery.count ?? 0;
          _statOutOfStock = oosQuery.count ?? 0;
          _statLowStock = lowStockQuery.count ?? 0;
        });
      }
    } catch (e) {
      print("Error fetching stats: $e");
    }
  }

  Future<void> _fetchProducts({
    bool isNext = false,
    bool isPrev = false,
  }) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final db = FirebaseFirestore.instance;
      Query query = db.collection("store_products");

      if (_selectedStatus != "All Status") {
        query = query.where("status", isEqualTo: _selectedStatus);
      }
      if (_selectedCategory != "All Categories") {
        query = query.where("category", isEqualTo: _selectedCategory);
      }
      query = query.orderBy("createdAt", descending: true);

      List<StoreProductModel> loadedProducts = [];

      if (_searchQuery.isNotEmpty) {
        // Fallback to local filtering for search
        final snapshot = await query.get();
        List<StoreProductModel> allMatches =
            snapshot.docs
                .map((doc) => StoreProductModel.fromFirestore(doc))
                .toList();

        final queryLower = _searchQuery.toLowerCase();
        allMatches =
            allMatches.where((p) {
              return p.productName.toLowerCase().contains(queryLower) ||
                  p.sku.toLowerCase().contains(queryLower);
            }).toList();

        if (isNext) {
          _currentPage++;
        } else if (isPrev && _currentPage > 1) {
          _currentPage--;
        } else if (!isNext && !isPrev) {
          _currentPage = 1;
        }

        int startIndex = (_currentPage - 1) * _pageSize;
        int endIndex = startIndex + _pageSize;

        if (endIndex >= allMatches.length) {
          endIndex = allMatches.length;
          _hasNextPage = false;
        } else {
          _hasNextPage = true;
        }

        if (startIndex < allMatches.length) {
          loadedProducts = allMatches.sublist(startIndex, endIndex);
        } else {
          loadedProducts = [];
        }
      } else {
        // Native Firestore cursor pagination
        if (isNext && _lastDocument != null) {
          _pageCursors.add(_lastDocument!);
          _currentPage++;
          query = query.startAfterDocument(_lastDocument!);
        } else if (isPrev && _currentPage > 1) {
          _currentPage--;
          _pageCursors.removeLast();
          if (_pageCursors.isNotEmpty) {
            query = query.startAfterDocument(_pageCursors.last);
          }
        } else if (!isNext && !isPrev) {
          _currentPage = 1;
          _pageCursors.clear();
        }

        query = query.limit(_pageSize);
        final snapshot = await query.get();

        _hasNextPage = snapshot.docs.length == _pageSize;
        if (snapshot.docs.isNotEmpty) {
          _lastDocument = snapshot.docs.last;
        }

        loadedProducts =
            snapshot.docs
                .map((doc) => StoreProductModel.fromFirestore(doc))
                .toList();
      }

      if (mounted) {
        setState(() {
          _products = loadedProducts;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Error fetching products: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  bool _can(String action) {
    return _session.hasPermission(Modules.storeProducts, action);
  }

  Future<void> _fetchCategories() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance
              .collection("store_product_categories")
              .orderBy("name")
              .get();
      if (mounted) {
        setState(() {
          _categories =
              snapshot.docs.map((doc) => doc['name'] as String).toList();
          if (_selectedCategory != "All Categories" &&
              !_categories.contains(_selectedCategory)) {
            _selectedCategory = "All Categories";
            _fetchProducts();
          }
        });
      }
    } catch (e) {
      print("Error fetching categories: $e");
    }
  }

  void _showCreateProductDialog({StoreProductModel? productToEdit}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => ProductFormDialog(
            productToEdit: productToEdit,
            categories: _categories,
            onSaved: () {
              _fetchProducts();
              _fetchStats();
            },
          ),
    );
  }

  Future<void> _deleteProduct(StoreProductModel product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(
              "Delete Product",
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
            ),
            content: Text(
              "Are you sure you want to delete '${product.productName}'?\nThis action cannot be undone.",
              style: GoogleFonts.inter(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  "Cancel",
                  style: GoogleFonts.inter(color: Colors.grey),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: Text(
                  "Delete",
                  style: GoogleFonts.inter(color: Colors.white),
                ),
              ),
            ],
          ),
    );

    if (confirm == true) {
      try {
        await FirebaseFirestore.instance
            .collection("store_products")
            .doc(product.id)
            .delete();
        if (product.imageFileId != null && product.imageFileId!.isNotEmpty) {
          try {
            await _productImageService.deleteProductImage(
              product.imageFileId!,
              product.imageProviderId ?? '',
            );
          } catch (e) {
            print("Error deleting image from ImageKit: $e");
          }
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Product deleted successfully.")),
          );
          _fetchProducts();
          _fetchStats();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Error deleting product: $e")));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF1F5F9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              controller: _verticalScrollController,
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStatsRow(),
                  const SizedBox(height: 24),
                  _buildToolbar(),
                  const SizedBox(height: 16),
                  _buildProductsTable(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    "Dashboard",
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.0),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  Text(
                    "Online Store",
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.0),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  Text(
                    "Store Products",
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                "Store Products",
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Manage products available in your online store.",
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
          if (_can(Perms.create))
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: _showCreateProductDialog,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: Text(
                    "Create Product",
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFC107),
                    foregroundColor: const Color(0xFF1E293B),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        _buildStatCard(
          "Total Products",
          _statTotalProducts.toString(),
          Icons.inventory_2_outlined,
          const Color(0xFF3B82F6),
        ),
        const SizedBox(width: 16),
        _buildStatCard(
          "Active Products",
          _statActiveProducts.toString(),
          Icons.check_circle_outline_rounded,
          const Color(0xFF10B981),
        ),
        const SizedBox(width: 16),
        _buildStatCard(
          "Out of Stock",
          _statOutOfStock.toString(),
          Icons.remove_shopping_cart_outlined,
          const Color(0xFFEF4444),
        ),
        const SizedBox(width: 16),
        _buildStatCard(
          "Low Stock",
          _statLowStock.toString(),
          Icons.warning_amber_rounded,
          const Color(0xFFF59E0B),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x05000000),
              blurRadius: 10,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: GoogleFonts.inter(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E293B),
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

  Widget _buildToolbar() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: "Search products by name or SKU...",
              hintStyle: GoogleFonts.inter(
                color: const Color(0xFF94A3B8),
                fontSize: 14,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: Color(0xFF94A3B8),
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: Color(0xFF3B82F6),
                  width: 1.5,
                ),
              ),
            ),
            style: GoogleFonts.inter(
              fontSize: 14,
              color: const Color(0xFF1E293B),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Container(
          width: 200,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedCategory,
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Color(0xFF64748B),
              ),
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF1E293B),
              ),
              items:
                  ["All Categories", ..._categories]
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedCategory = val);
                  _onFilterChanged();
                }
              },
            ),
          ),
        ),
        const SizedBox(width: 16),
        Container(
          width: 160,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedStatus,
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Color(0xFF64748B),
              ),
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF1E293B),
              ),
              items:
                  ["All Status", "Active", "Inactive"]
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedStatus = val);
                  _onFilterChanged();
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProductsTable() {
    if (_isLoading) {
      return Container(
        height: 300,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: Color(0xFFFFC107)),
        ),
      );
    }

    if (_products.isEmpty) {
      return _buildEmptyState();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              return Scrollbar(
                controller: _horizontalScrollController,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _horizontalScrollController,
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: DataTable(
                      headingRowHeight: 56,
                      dataRowMinHeight: 72,
                      dataRowMaxHeight: 72,
                      horizontalMargin: 24,
                      columnSpacing: 24,
                      headingRowColor: MaterialStateProperty.all(
                        const Color(0xFFF8FAFC),
                      ),
                      border: const TableBorder(
                        horizontalInside: BorderSide(color: Color(0xFFF1F5F9)),
                      ),
                      columns: [
                        DataColumn(label: _tableHeader("Product")),
                        DataColumn(label: _tableHeader("Category")),
                        DataColumn(label: _tableHeader("Price")),
                        DataColumn(label: _tableHeader("Stock")),
                        DataColumn(label: _tableHeader("SKU")),
                        DataColumn(label: _tableHeader("Status")),
                        if (_can(Perms.edit) || _can(Perms.delete))
                          DataColumn(label: _tableHeader("Actions")),
                      ],
                      rows:
                          _products.map((product) {
                            return DataRow(
                              cells: [
                                DataCell(_buildProductCell(product)),
                                DataCell(
                                  Text(
                                    product.category,
                                    style: _rowTextStyle(),
                                  ),
                                ),
                                DataCell(_buildPriceCell(product)),
                                DataCell(
                                  _buildStockCell(product.stockQuantity),
                                ),
                                DataCell(
                                  Text(
                                    product.sku.isEmpty ? "-" : product.sku,
                                    style: _rowTextStyle(),
                                  ),
                                ),
                                DataCell(_buildStatusBadge(product.status)),
                                if (_can(Perms.edit) || _can(Perms.delete))
                                  DataCell(_buildActionsCell(product)),
                              ],
                            );
                          }).toList(),
                    ),
                  ),
                ),
              );
            },
          ),
          if (!_isLoading && _products.isNotEmpty) _buildPaginationFooter(),
        ],
      ),
    );
  }

  Widget _buildPaginationFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                "Rows per page: ",
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  isDense: true,
                  value: _pageSize,
                  items:
                      [10, 20, 50].map((size) {
                        return DropdownMenuItem<int>(
                          value: size,
                          child: Text(
                            size.toString(),
                            style: GoogleFonts.inter(fontSize: 14),
                          ),
                        );
                      }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _pageSize = val;
                        _currentPage = 1;
                        _pageCursors.clear();
                      });
                      _fetchProducts();
                    }
                  },
                ),
              ),
            ],
          ),
          Row(
            children: [
              Text(
                "Page $_currentPage",
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(width: 16),
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed:
                    _currentPage > 1 && !_isLoading
                        ? () => _fetchProducts(isPrev: true)
                        : null,
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed:
                    _hasNextPage && !_isLoading
                        ? () => _fetchProducts(isNext: true)
                        : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tableHeader(String text) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF64748B),
        letterSpacing: 0.5,
      ),
    );
  }

  TextStyle _rowTextStyle() {
    return GoogleFonts.inter(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: const Color(0xFF1E293B),
    );
  }

  Widget _buildProductCell(StoreProductModel product) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child:
                product.imageUrl.isNotEmpty
                    ? Image.network(
                      product.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder:
                          (context, error, stackTrace) => const Icon(
                            Icons.image_not_supported_rounded,
                            color: Color(0xFF94A3B8),
                          ),
                    )
                    : const Icon(
                      Icons.inventory_2_rounded,
                      color: Color(0xFF94A3B8),
                    ),
          ),
        ),
        const SizedBox(width: 16),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.productName,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1E293B),
              ),
            ),
            if (product.description.isNotEmpty)
              Text(
                product.description.length > 30
                    ? '${product.description.substring(0, 30)}...'
                    : product.description,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildPriceCell(StoreProductModel product) {
    if (product.discountPrice > 0 && product.discountPrice < product.price) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "₹${product.discountPrice.toStringAsFixed(2)}",
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF10B981),
            ),
          ),
          Text(
            "₹${product.price.toStringAsFixed(2)}",
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF94A3B8),
              decoration: TextDecoration.lineThrough,
            ),
          ),
        ],
      );
    }
    return Text("₹${product.price.toStringAsFixed(2)}", style: _rowTextStyle());
  }

  Widget _buildStockCell(int stock) {
    Color color;
    if (stock <= 0) {
      color = const Color(0xFFEF4444);
    } else if (stock <= 5) {
      color = const Color(0xFFF59E0B);
    } else {
      color = const Color(0xFF1E293B);
    }

    return Text(
      stock.toString(),
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: color,
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final isActive = status.toLowerCase() == 'active';
    final displayStatus =
        status.isNotEmpty
            ? status[0].toUpperCase() + status.substring(1).toLowerCase()
            : status;
    final color = isActive ? const Color(0xFF10B981) : const Color(0xFF64748B);
    final bgColor =
        isActive ? const Color(0xFFECFDF5) : const Color(0xFFF1F5F9);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(
        displayStatus,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildActionsCell(StoreProductModel product) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.remove_red_eye_outlined, size: 20),
          color: const Color(0xFF64748B),
          tooltip: "View Details",
          onPressed: () => _showProductDetailsModal(product),
          splashRadius: 20,
        ),
        if (_can(Perms.edit))
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            color: const Color(0xFF3B82F6),
            tooltip: "Edit Product",
            onPressed: () => _showCreateProductDialog(productToEdit: product),
            splashRadius: 20,
          ),
        if (_can(Perms.delete))
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            color: const Color(0xFFEF4444),
            tooltip: "Delete Product",
            onPressed: () => _deleteProduct(product),
            splashRadius: 20,
          ),
      ],
    );
  }

  void _showProductDetailsModal(StoreProductModel product) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            width: 600,
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.85,
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Product Details",
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Basic Info
                        _buildDetailRow("Name", product.productName),
                        if (product.brand.isNotEmpty)
                          _buildDetailRow("Brand", product.brand),
                        _buildDetailRow(
                          "Category",
                          "${product.category} > ${product.subcategory}",
                        ),
                        _buildDetailRow(
                          "Price",
                          "₹${product.price} (Selling: ₹${product.discountPrice})",
                        ),
                        _buildDetailRow(
                          "Total Stock",
                          "${product.stockQuantity}",
                        ),
                        if (product.sku.isNotEmpty)
                          _buildDetailRow("SKU", product.sku),
                        _buildDetailRow("Status", product.status),
                        if (product.description.isNotEmpty)
                          _buildDetailRow("Description", product.description),
                        const SizedBox(height: 16),

                        // Delivery
                        Text(
                          "Delivery & Return",
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildDetailRow(
                          "Delivery Charge",
                          product.deliveryCharge > 0
                              ? "₹${product.deliveryCharge}"
                              : "Free Shipping",
                        ),
                        if (product.delivery != null &&
                            product.delivery!.containsKey('paymentOption'))
                          _buildDetailRow(
                            "Payment Option",
                            product.delivery!['paymentOption'],
                          ),
                        _buildDetailRow(
                          "Return Policy",
                          product.returnPolicy ?? "Return available",
                        ),

                        const SizedBox(height: 16),
                        // Variants
                        if (product.hasVariants &&
                            product.variants != null &&
                            product.variants!.isNotEmpty) ...[
                          Text(
                            "Variants",
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...product.variants!.map((v) {
                            final attrs = v['attributes'] as Map? ?? {};
                            final attrString = attrs.entries
                                .map((e) => "${e.key}: ${e.value}")
                                .join(", ");
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      attrString,
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    "Stock: ${v['stockQuantity']} | ₹${v['price']}",
                                    style: GoogleFonts.inter(),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: GoogleFonts.inter(
                color: const Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(color: const Color(0xFF1E293B)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 80),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "No Products Yet",
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Create your first product to start selling through the online store.",
            style: GoogleFonts.inter(
              fontSize: 14,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 24),
          if (_can(Perms.create))
            ElevatedButton.icon(
              onPressed: _showCreateProductDialog,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(
                "Create Product",
                style: GoogleFonts.inter(fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC107),
                foregroundColor: const Color(0xFF1E293B),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

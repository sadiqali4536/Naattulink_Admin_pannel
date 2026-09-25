import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:swiftclean_admin/MVVM/model/models/admin_model.dart';
import 'package:swiftclean_admin/MVVM/utils/printer_helper.dart';

import 'package:intl/intl.dart';
import 'package:swiftclean_admin/MVVM/utils/rbac_session.dart';

class TitleCaseTextInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue;
    }

    bool hasTrailingSpace = newValue.text.endsWith(' ');

    String formattedText = newValue.text
        .split(' ')
        .map((word) {
          if (word.isEmpty) return '';
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');

    if (hasTrailingSpace && !formattedText.endsWith(' ')) {
      formattedText += ' ';
    }

    return TextEditingValue(text: formattedText, selection: newValue.selection);
  }
}

class CategoryModel {
  final String id;
  final String title;
  final String description;
  final int totalServices;
  String status;
  final String createdOn;
  final String iconType;
  final double price;
  final String imageUrl;

  CategoryModel({
    required this.id,
    required this.title,
    required this.description,
    required this.totalServices,
    required this.status,
    required this.createdOn,
    required this.iconType,
    required this.price,
    required this.imageUrl,
  });

  factory CategoryModel.fromMap(Map<String, dynamic> map, String id) {
    return CategoryModel(
      id: id,
      title: map['title'] ?? map['name'] ?? '',
      description: map['description'] ?? '',
      totalServices: map['totalServices'] ?? 0,
      status: map['status'] ?? 'Active',
      createdOn: map['createdOn'] ?? '',
      iconType: map['iconType'] ?? 'Home',
      price: (map['price'] ?? 0.0).toDouble(),
      imageUrl: map['imageUrl'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'totalServices': totalServices,
      'status': status,
      'createdOn': createdOn,
      'iconType': iconType,
      'price': price,
      'imageUrl': imageUrl,
    };
  }
}

class ServiceCategoriesPage extends StatefulWidget {
  const ServiceCategoriesPage({super.key});

  @override
  State<ServiceCategoriesPage> createState() => _ServiceCategoriesPageState();
}

class _ServiceCategoriesPageState extends State<ServiceCategoriesPage> {
  final ScrollController _verticalScrollController = ScrollController();
  final ScrollController _horizontalScrollController = ScrollController();

  String _searchQuery = "";
  int _pageSize = 10;
  int _currentPage = 1;

  // The hardcoded _categoriesList has been removed. We now stream from Firestore.

  Set<String> _selectedCategories = {};
  late Stream<QuerySnapshot> _categoriesStream;

  @override
  void initState() {
    super.initState();
    _categoriesStream =
        FirebaseFirestore.instance.collection('categories').snapshots();
  }

  @override
  void dispose() {
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  Future<void> _deleteSelectedCategories() async {
    final bool confirm =
        await showDialog(
          context: context,
          builder:
              (context) => AlertDialog(
                title: Text(
                  "Delete Categories",
                  style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                ),
                content: Text(
                  "Are you sure you want to delete ${_selectedCategories.length} selected categories?",
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text("Cancel"),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                    child: const Text(
                      "Delete",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
        ) ??
        false;

    if (!confirm) return;

    try {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();
      for (String id in _selectedCategories) {
        batch.delete(db.collection('categories').doc(id));
      }
      await batch.commit();

      setState(() {
        _selectedCategories.clear();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Categories deleted successfully!")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error deleting categories: $e")),
        );
      }
    }
  }

  void _openCreateCategoryDialog() {
    if (!RbacSession().hasPermission(Modules.services, 'manage_categories')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Access Denied: You do not have permission to manage categories.",
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _ServicesCreateCategoryDialogWidget(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final bool isSmall = width < 950;

        return StreamBuilder<QuerySnapshot>(
          stream: _categoriesStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: const Color(0xFFFFC107),
                ),
              );
            }

            final List<CategoryModel> categoriesList = [];
            if (snapshot.hasData) {
              for (var doc in snapshot.data!.docs) {
                final data = doc.data() as Map<String, dynamic>;
                categoriesList.add(CategoryModel.fromMap(data, doc.id));
              }
            }

            final filteredList =
                categoriesList.where((cat) {
                  return cat.title.toLowerCase().contains(
                        _searchQuery.toLowerCase(),
                      ) ||
                      cat.description.toLowerCase().contains(
                        _searchQuery.toLowerCase(),
                      );
                }).toList();

            final int totalFiltered = filteredList.length;
            final int totalPages = (totalFiltered / _pageSize).ceil();
            if (_currentPage > totalPages && totalPages > 0) {
              // Ensure we don't end up on a non-existent page after filtering
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted)
                  setState(() {
                    _currentPage = totalPages;
                  });
              });
            }

            final int safeCurrentPage =
                (_currentPage > totalPages && totalPages > 0)
                    ? totalPages
                    : _currentPage;
            final int startIndex = (safeCurrentPage - 1) * _pageSize;
            int endIndex = startIndex + _pageSize;
            if (endIndex > totalFiltered) endIndex = totalFiltered;

            final List<CategoryModel> paginatedList =
                totalFiltered > 0
                    ? filteredList.sublist(startIndex, endIndex)
                    : [];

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
                    _buildStatsGrid(isSmall, categoriesList),
                    const SizedBox(height: 24),
                    _buildFiltersCard(isSmall, filteredList),
                    const SizedBox(height: 20),
                    _buildTableCard(
                      paginatedList,
                      width,
                      totalFiltered,
                      startIndex,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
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
              "Categories",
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
                  "Categories",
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
        if (RbacSession().hasPermission(Modules.services, 'manage_categories'))
          Row(
            children: [
              if (_selectedCategories.isNotEmpty)
                ElevatedButton.icon(
                  onPressed: _deleteSelectedCategories,
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: Text(
                    "Delete (${_selectedCategories.length})",
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              if (_selectedCategories.isNotEmpty) const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _openCreateCategoryDialog,
                icon: const Icon(Icons.add, size: 16),
                label: Text(
                  "Add New Category",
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildStatsGrid(bool isSmall, List<CategoryModel> categoriesList) {
    int crossAxisCount = 5;
    if (isSmall) {
      crossAxisCount = 2;
    }

    final totalCategories = categoriesList.length;
    final activeCategories =
        categoriesList.where((c) => c.status == 'Active').length;
    final inactiveCategories =
        categoriesList.where((c) => c.status != 'Active').length;
    int totalServices = categoriesList.fold(
      0,
      (sum, item) => sum + item.totalServices,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final double itemWidth =
            (constraints.maxWidth - (crossAxisCount - 1) * 16) / crossAxisCount;
        const double itemHeight = 115;
        final double aspectRatio = itemWidth / itemHeight;

        final cards = [
          _buildStatsCard(
            title: "Total Categories",
            value: "$totalCategories",
            subtitle: "All service categories",
            icon: Icons.grid_view_rounded,
            color: const Color(0xFF3B82F6),
            bgColor: const Color(0xFFEFF6FF),
          ),
          _buildStatsCard(
            title: "Active Categories",
            value: "$activeCategories",
            subtitle: "Currently active",
            icon: Icons.check_circle_outline_rounded,
            color: const Color(0xFF10B981),
            bgColor: const Color(0xFFECFDF5),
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
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                  overflow: TextOverflow.ellipsis,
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

  Widget _buildFiltersCard(bool isSmall, List<CategoryModel> filteredList) {
    final searchField = SizedBox(
      width: isSmall ? double.infinity : 280,
      height: 38,
      child: TextFormField(
        onChanged: (val) => setState(() => _searchQuery = val),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          fillColor: Colors.white,
          filled: true,
          hintText: "Search by category name...",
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
          const Spacer(),
          if (RbacSession().hasPermission(Modules.services, 'export'))
            exportButton,
        ],
      ),
    );
  }

  Widget _buildTableCard(
    List<CategoryModel> categories,
    double screenWidth,
    int totalFiltered,
    int startIndex,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                    constraints: BoxConstraints(
                      minWidth:
                          constraints.maxWidth > 800
                              ? constraints.maxWidth
                              : 800,
                    ),
                    child: DataTable(
                      onSelectAll: (selected) {
                        if (selected != null) {
                          setState(() {
                            if (selected) {
                              _selectedCategories.addAll(
                                categories.map((e) => e.id),
                              );
                            } else {
                              _selectedCategories.clear();
                            }
                          });
                        }
                      },
                      headingRowColor: MaterialStateProperty.all(
                        const Color(0xFFF8FAFC),
                      ),
                      columns: [
                        DataColumn(
                          label: Text(
                            "No.",
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF475569),
                            ),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            "Category",
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF475569),
                            ),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            "Created On",
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF475569),
                            ),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            "Actions",
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF475569),
                            ),
                          ),
                        ),
                      ],
                      rows:
                          categories.asMap().entries.map((entry) {
                            final index = entry.key;
                            final cat = entry.value;
                            return DataRow(
                              selected: _selectedCategories.contains(cat.id),
                              onSelectChanged: (selected) {
                                if (selected != null) {
                                  setState(() {
                                    if (selected) {
                                      _selectedCategories.add(cat.id);
                                    } else {
                                      _selectedCategories.remove(cat.id);
                                    }
                                  });
                                }
                              },
                              cells: [
                                DataCell(
                                  Text(
                                    (startIndex + index + 1).toString(),
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: const Color(0xFF64748B),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    cat.title,
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF0F172A),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    cat.createdOn,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _buildActionButton(
                                        Icons.edit_outlined,
                                        Colors.blue,
                                        () {
                                          // Edit
                                        },
                                        'manage_categories',
                                      ),
                                      const SizedBox(width: 8),
                                      _buildActionButton(
                                        Icons.delete_outline_rounded,
                                        Colors.red,
                                        () {
                                          _showDeleteConfirmationDialog(cat);
                                        },
                                        'manage_categories',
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
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _buildTableFooter(totalFiltered),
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

  Widget _buildStatusBadge(String status) {
    final bool isActive = status == "Active";
    final Color color =
        isActive ? const Color(0xFF10B981) : const Color(0xFFF59E0B);
    final Color bgColor =
        isActive ? const Color(0xFFECFDF5) : const Color(0xFFFEF3C7);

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
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }

  Widget _buildTableFooter(int totalFiltered) {
    int totalPages = (totalFiltered / _pageSize).ceil();
    if (totalPages == 0) totalPages = 1;
    int startItem = (_currentPage - 1) * _pageSize + 1;
    int endItem = startItem + _pageSize - 1;
    if (endItem > totalFiltered) endItem = totalFiltered;
    if (totalFiltered == 0) {
      startItem = 0;
      endItem = 0;
    }

    return Row(
      children: [
        Text(
          "Showing $startItem to $endItem of $totalFiltered categories",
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
                  _currentPage > 1
                      ? () {
                        setState(() {
                          _currentPage--;
                        });
                      }
                      : null,
            ),
            InkWell(
              onTap: () {},
              borderRadius: BorderRadius.circular(6),
              child: Container(
                width: 28,
                height: 28,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Center(
                  child: Text(
                    "$_currentPage",
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right_rounded, size: 18),
              onPressed:
                  _currentPage < totalPages
                      ? () {
                        setState(() {
                          _currentPage++;
                        });
                      }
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
            value: _pageSize,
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
              DropdownMenuItem(value: 50, child: Text("50 / page")),
            ],
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _pageSize = val;
                  _currentPage = 1;
                });
              }
            },
          ),
        ),
      ],
    );
  }

  void _showDeleteConfirmationDialog(CategoryModel cat) {
    if (!RbacSession().hasPermission(Modules.services, 'manage_categories')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Access Denied: You do not have permission to delete categories.",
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
              "Delete Category",
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
            ),
            content: Text(
              "Are you sure you want to delete ${cat.title}? This action cannot be undone.",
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
                  // Close the dialog first
                  Navigator.pop(context);

                  try {
                    // Delete the document from Firestore
                    await FirebaseFirestore.instance
                        .collection('categories')
                        .doc(cat.id)
                        .delete();

                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Category deleted successfully."),
                        ),
                      );
                    }
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Failed to delete category: $error"),
                        ),
                      );
                    }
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

  Future<void> _exportToPdf(List<CategoryModel> filteredList) async {
    if (!RbacSession().hasPermission(Modules.services, 'export')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Access Denied: You do not have permission to export categories.",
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
      printCategoriesList(filteredList);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error exporting: $e")));
      }
    }
  }
}

class _ServicesCreateCategoryDialogWidget extends StatefulWidget {
  const _ServicesCreateCategoryDialogWidget();

  @override
  State<_ServicesCreateCategoryDialogWidget> createState() =>
      _ServicesCreateCategoryDialogWidgetState();
}

class _ServicesCreateCategoryDialogWidgetState
    extends State<_ServicesCreateCategoryDialogWidget> {
  int _selectedTab = 0; // 0 = Manual, 1 = Bulk Paste

  // Manual State
  final _titleController = TextEditingController();
  bool _isSaving = false;

  // Bulk Paste State
  final _pasteController = TextEditingController();
  bool _isParsing = false;
  List<Map<String, dynamic>> _previewRows = [];
  int _validCount = 0;
  int _duplicateCount = 0;
  int _invalidCount = 0;
  bool _isImporting = false;
  int _importProgress = 0;
  String? _importResult;

  @override
  void dispose() {
    _titleController.dispose();
    _pasteController.dispose();
    super.dispose();
  }

  Future<void> _parseAndValidateText() async {
    final pastedText = _pasteController.text;
    if (pastedText.trim().isEmpty) {
      return;
    }

    setState(() {
      _isParsing = true;
      _importResult = null;
      _previewRows = [];
    });

    try {
      final db = FirebaseFirestore.instance;
      final query = await db.collection("categories").get();
      final existingCategories =
          query.docs
              .map(
                (doc) =>
                    doc.data().containsKey('title')
                        ? doc['title'].toString().toLowerCase().trim()
                        : (doc.data().containsKey('name')
                            ? doc['name'].toString().toLowerCase().trim()
                            : ''),
              )
              .toSet();

      final lines = const LineSplitter().convert(pastedText);

      int valid = 0;
      int dup = 0;
      int inv = 0;
      List<Map<String, dynamic>> preview = [];
      Set<String> processedNames = {};

      for (int i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trim().isEmpty) continue;

        final rawName = line.trim();

        if (rawName.isEmpty) {
          preview.add({'name': rawName, 'status': 'Invalid'});
          inv++;
          continue;
        }

        final formattedName = rawName
            .split(' ')
            .map(
              (w) =>
                  w.isEmpty
                      ? ''
                      : w[0].toUpperCase() + w.substring(1).toLowerCase(),
            )
            .join(' ');

        final lowerName = formattedName.toLowerCase();
        if (existingCategories.contains(lowerName) ||
            processedNames.contains(lowerName)) {
          preview.add({'name': formattedName, 'status': 'Duplicate'});
          dup++;
        } else {
          preview.add({'name': formattedName, 'status': 'Ready'});
          valid++;
          processedNames.add(lowerName);
        }
      }

      setState(() {
        _previewRows = preview;
        _validCount = valid;
        _duplicateCount = dup;
        _invalidCount = inv;
        _isParsing = false;
      });
    } catch (e) {
      setState(() {
        _isParsing = false;
        _importResult = "Error parsing text: $e";
      });
    }
  }

  Future<void> _importBulk() async {
    setState(() {
      _isImporting = true;
      _importProgress = 0;
    });

    final validCategories =
        _previewRows
            .where((row) => row['status'] == 'Ready')
            .map((row) => row['name'] as String)
            .toList();

    int totalProcessed = 0;
    final db = FirebaseFirestore.instance;

    for (int i = 0; i < validCategories.length; i += 400) {
      final batch = db.batch();
      final end =
          (i + 400 < validCategories.length) ? i + 400 : validCategories.length;
      final chunk = validCategories.sublist(i, end);

      for (String name in chunk) {
        final docRef = db.collection("categories").doc();
        batch.set(docRef, {
          'title': name,
          'description': '',
          'totalServices': 0,
          'status': 'Active',
          'createdOn': DateFormat('MMM dd, yyyy').format(DateTime.now()),
          'iconType': 'Home',
          'price': 0.0,
          'imageUrl': '',
        });
      }

      try {
        await batch.commit();
        totalProcessed += chunk.length;
        setState(() {
          _importProgress = totalProcessed;
        });
      } catch (e) {
        setState(() {
          _importResult =
              "Upload partially completed.\n\nSuccessfully added: $totalProcessed\nRemaining: ${validCategories.length - totalProcessed}\n\nError: $e";
          _isImporting = false;
        });
        return;
      }
    }

    setState(() {
      _isImporting = false;
      _importResult =
          "Categories uploaded successfully.\n\nAdded: $totalProcessed\nSkipped duplicates: $_duplicateCount\nInvalid: $_invalidCount";
    });
  }

  Future<void> _saveManual() async {
    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill in all required fields.")),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final db = FirebaseFirestore.instance;
      final duplicateCheck = await db.collection("categories").get();
      bool exists = duplicateCheck.docs.any((doc) {
        final docTitle =
            doc.data().containsKey('title')
                ? doc['title'].toString()
                : (doc.data().containsKey('name')
                    ? doc['name'].toString()
                    : '');
        return docTitle.toLowerCase() ==
            _titleController.text.toLowerCase().trim();
      });

      if (exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("This category already exists.")),
          );
        }
        setState(() => _isSaving = false);
        return;
      }

      final newCategory = CategoryModel(
        id: '',
        title: _titleController.text.trim(),
        description: '',
        totalServices: 0,
        status: "Active",
        createdOn: DateFormat('MMM dd, yyyy').format(DateTime.now()),
        iconType: "Home",
        price: 0.0,
        imageUrl: '',
      );

      await db.collection('categories').add(newCategory.toMap());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Category created successfully!")),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 600,
        height: _selectedTab == 1 ? 600 : null,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Create Category",
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close,
                    size: 20,
                    color: Color(0xFF64748B),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildTab(0, "Manual"),
                const SizedBox(width: 8),
                _buildTab(1, "Bulk Paste"),
              ],
            ),
            const SizedBox(height: 24),
            _selectedTab == 0
                ? _buildManualTab()
                : Expanded(child: _buildBulkTab()),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(int index, String title) {
    bool isSelected = _selectedTab == index;
    return InkWell(
      onTap: () => setState(() => _selectedTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? const Color(0xFF047857).withOpacity(0.1)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color:
                isSelected ? const Color(0xFF047857) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          title,
          style: GoogleFonts.inter(
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color:
                isSelected ? const Color(0xFF047857) : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildManualTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                "Title ",
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
              ),
              Text(
                "*",
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _titleController,
            maxLength: 80,
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(
                Icons.local_offer_outlined,
                color: Color(0xFF047857),
                size: 20,
              ),
              hintText: "Enter category title",
              hintStyle: GoogleFonts.inter(
                color: const Color(0xFF94A3B8),
                fontSize: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFF047857)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: Color(0xFF047857),
                  width: 1.5,
                ),
              ),
            ),
            style: GoogleFonts.inter(fontSize: 14),
          ),
          const SizedBox(height: 24),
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
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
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
                onPressed: _isSaving ? null : _saveManual,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF047857),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  elevation: 0,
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
                            color: Colors.white,
                          ),
                        )
                        : Text(
                          "Save Category",
                          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                        ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBulkTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Bulk Add Categories",
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        Text(
          "Paste one category name per line. Empty lines will be ignored and duplicate categories will be skipped.",
          style: GoogleFonts.inter(
            fontSize: 13,
            color: const Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 16),
        if (_previewRows.isEmpty && _importResult == null)
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: _pasteController,
              builder: (context, value, child) {
                return TextField(
                  controller: _pasteController,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: InputDecoration(
                    hintText:
                        "Paste category names here...\n\nExample:\nCleaning\nPlumbing\nElectrical\nCarpentry",
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: Color(0xFF047857),
                        width: 1.5,
                      ),
                    ),
                  ),
                );
              },
            ),
          )
        else if (_isParsing)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (_importResult != null)
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF10B981).withOpacity(0.2),
                ),
              ),
              child: Text(
                _importResult!,
                style: GoogleFonts.inter(
                  color: const Color(0xFF065F46),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          )
        else
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Preview",
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildCountChip(
                        "Total Lines: ${_previewRows.length}",
                        Colors.blue,
                      ),
                      const SizedBox(width: 8),
                      _buildCountChip(
                        "Ready to Upload: $_validCount",
                        Colors.green,
                      ),
                      const SizedBox(width: 8),
                      _buildCountChip(
                        "Duplicates: $_duplicateCount",
                        Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      _buildCountChip("Invalid: $_invalidCount", Colors.red),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListView.separated(
                      itemCount: _previewRows.length,
                      separatorBuilder:
                          (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final row = _previewRows[index];
                        final isReady = row['status'] == 'Ready';
                        return ListTile(
                          dense: true,
                          title: Text(row['name']),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  isReady
                                      ? Colors.green.withOpacity(0.1)
                                      : Colors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              row['status'],
                              style: TextStyle(
                                fontSize: 12,
                                color:
                                    isReady
                                        ? Colors.green[700]
                                        : Colors.orange[700],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (_previewRows.isEmpty && _importResult == null)
              ValueListenableBuilder(
                valueListenable: _pasteController,
                builder: (context, value, child) {
                  return OutlinedButton(
                    onPressed:
                        _pasteController.text.trim().isEmpty
                            ? null
                            : () => _pasteController.clear(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      "Clear",
                      style: GoogleFonts.inter(color: const Color(0xFF475569)),
                    ),
                  );
                },
              )
            else
              OutlinedButton(
                onPressed:
                    (_isParsing || _isImporting)
                        ? null
                        : () {
                          setState(() {
                            _previewRows = [];
                            _importResult = null;
                            _pasteController.clear();
                          });
                        },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  "Reset",
                  style: GoogleFonts.inter(color: const Color(0xFF475569)),
                ),
              ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed:
                  (_isParsing || _isImporting)
                      ? null
                      : () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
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
            if (_previewRows.isEmpty && _importResult == null)
              ValueListenableBuilder(
                valueListenable: _pasteController,
                builder: (context, value, child) {
                  return ElevatedButton(
                    onPressed:
                        _pasteController.text.trim().isEmpty || _isParsing
                            ? null
                            : _parseAndValidateText,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E293B),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      "Convert & Preview",
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                    ),
                  );
                },
              )
            else
              ElevatedButton(
                onPressed:
                    (_validCount == 0 ||
                            _isImporting ||
                            _isParsing ||
                            _importResult != null)
                        ? null
                        : _importBulk,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF047857),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child:
                    _isImporting
                        ? Text("Uploading $_importProgress / $_validCount...")
                        : Text(
                          "Upload Categories",
                          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                        ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildCountChip(String text, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.shade200),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 12,
          color: color.shade700,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

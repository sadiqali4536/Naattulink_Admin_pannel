import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:swiftclean_admin/MVVM/model/models/admin_model.dart';
import 'package:swiftclean_admin/MVVM/utils/rbac_session.dart';

class StoreCategoriesPage extends StatefulWidget {
  const StoreCategoriesPage({super.key});

  @override
  State<StoreCategoriesPage> createState() => _StoreCategoriesPageState();
}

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

class _StoreCategoriesPageState extends State<StoreCategoriesPage> {
  final ScrollController _horizontalScrollController = ScrollController();
  final ScrollController _verticalScrollController = ScrollController();
  final _session = RbacSession();

  int _pageSize = 10;
  int _currentPage = 1;
  List<DocumentSnapshot> _pageCursors = [];
  DocumentSnapshot? _lastDocument;
  bool _hasNextPage = true;
  bool _isLoading = true;
  List<DocumentSnapshot> _categories = [];
  int _totalCategories = 0;
  Set<String> _selectedCategories = {};

  bool _can(String action) {
    return _session.hasPermission(Modules.storeProducts, action);
  }

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  Future<void> _fetchCategories({
    bool isNext = false,
    bool isPrev = false,
  }) async {
    setState(() => _isLoading = true);
    try {
      final totalQuery =
          await FirebaseFirestore.instance
              .collection("store_product_categories")
              .count()
              .get();
      int totalCount = totalQuery.count ?? 0;

      Query query = FirebaseFirestore.instance
          .collection("store_product_categories")
          .orderBy("createdAt", descending: true);

      if (isNext && _lastDocument != null) {
        _pageCursors.add(_lastDocument!);
        _currentPage++;
        query = query.startAfterDocument(_lastDocument!);
      } else if (isPrev && _currentPage > 1) {
        _currentPage--;
        _pageCursors.removeLast();
        if (isPrev && _pageCursors.isNotEmpty) {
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

      if (mounted) {
        setState(() {
          _categories = snapshot.docs;
          _totalCategories = totalCount;
          _isLoading = false;
          _selectedCategories.clear(); // Clear selection on page change
        });
      }
    } catch (e) {
      print("Error fetching categories: $e");
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _horizontalScrollController.dispose();
    _verticalScrollController.dispose();
    super.dispose();
  }

  void _showCreateCategoryDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) =>
              _CreateCategoryDialogWidget(onCreated: () => _fetchCategories()),
    );
  }

  void _showEditCategoryDialog(DocumentSnapshot categoryDoc) {
    final formKey = GlobalKey<FormState>();
    final oldName = categoryDoc['name'] as String;
    String categoryName = oldName
        .split(' ')
        .map(
          (w) =>
              w.isEmpty
                  ? ''
                  : w[0].toUpperCase() + w.substring(1).toLowerCase(),
        )
        .join(' ');
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => StatefulBuilder(
            builder: (context, setStateDialog) {
              return Dialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  width: 400,
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Edit Product Category",
                          style: GoogleFonts.inter(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Category Name *",
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: const Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          initialValue: categoryName,
                          textCapitalization: TextCapitalization.words,
                          inputFormatters: [TitleCaseTextInputFormatter()],
                          decoration: InputDecoration(
                            hintText: "Enter category name",
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(
                                color: Color(0xFF3B82F6),
                                width: 1.5,
                              ),
                            ),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty)
                              return "Required";
                            return null;
                          },
                          onSaved: (val) => categoryName = val!.trim(),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              onPressed:
                                  isSaving
                                      ? null
                                      : () => Navigator.pop(dialogContext),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 14,
                                ),
                                side: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: Text(
                                "Cancel",
                                style: GoogleFonts.inter(
                                  color: const Color(0xFF475569),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton(
                              onPressed:
                                  isSaving
                                      ? null
                                      : () async {
                                        if (!formKey.currentState!.validate())
                                          return;
                                        formKey.currentState!.save();

                                        categoryName = categoryName
                                            .split(' ')
                                            .map(
                                              (w) =>
                                                  w.isEmpty
                                                      ? ''
                                                      : w[0].toUpperCase() +
                                                          w
                                                              .substring(1)
                                                              .toLowerCase(),
                                            )
                                            .join(' ');

                                        if (categoryName == oldName) {
                                          Navigator.pop(dialogContext);
                                          return;
                                        }

                                        setStateDialog(() => isSaving = true);

                                        try {
                                          final db = FirebaseFirestore.instance;
                                          final duplicateCheck =
                                              await db
                                                  .collection(
                                                    "store_product_categories",
                                                  )
                                                  .get();
                                          bool exists = duplicateCheck.docs.any(
                                            (doc) =>
                                                doc.id != categoryDoc.id &&
                                                doc['name']
                                                        .toString()
                                                        .toLowerCase() ==
                                                    categoryName.toLowerCase(),
                                          );

                                          if (exists) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  "This category already exists.",
                                                ),
                                              ),
                                            );
                                            setStateDialog(
                                              () => isSaving = false,
                                            );
                                            return;
                                          }

                                          await db
                                              .collection(
                                                "store_product_categories",
                                              )
                                              .doc(categoryDoc.id)
                                              .update({
                                                'name': categoryName,
                                                'updatedAt':
                                                    FieldValue.serverTimestamp(),
                                              });

                                          // Cascade update to all products
                                          final productsCheck =
                                              await db
                                                  .collection("store_products")
                                                  .where(
                                                    "category",
                                                    isEqualTo: oldName,
                                                  )
                                                  .get();
                                          if (productsCheck.docs.isNotEmpty) {
                                            WriteBatch batch = db.batch();
                                            for (var pDoc
                                                in productsCheck.docs) {
                                              batch.update(pDoc.reference, {
                                                'category': categoryName,
                                              });
                                            }
                                            await batch.commit();
                                          }

                                          if (mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  "Category updated successfully!",
                                                ),
                                              ),
                                            );
                                            Navigator.pop(dialogContext);
                                            _fetchCategories();
                                          }
                                        } catch (e) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text("Error: $e"),
                                            ),
                                          );
                                          setStateDialog(
                                            () => isSaving = false,
                                          );
                                        }
                                      },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFC107),
                                foregroundColor: const Color(0xFF1E293B),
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
                                  isSaving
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
            },
          ),
    );
  }

  Future<void> _deleteCategory(DocumentSnapshot categoryDoc) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(
              "Delete Category",
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
            ),
            content: Text(
              "Are you sure you want to delete '${categoryDoc['name']}'? This action cannot be undone.\nNote: Existing products in this category will not be deleted, but they will retain the deleted category name.",
              style: GoogleFonts.inter(color: Colors.grey.shade700),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  "Cancel",
                  style: GoogleFonts.inter(color: Colors.grey.shade600),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                ),
                child: Text(
                  "Delete",
                  style: GoogleFonts.inter(color: Colors.white),
                ),
              ),
            ],
          ),
    );

    if (confirm != true) return;

    try {
      await FirebaseFirestore.instance
          .collection("store_product_categories")
          .doc(categoryDoc.id)
          .delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Category deleted successfully.")),
        );
        _fetchCategories();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to delete category: $e")),
        );
      }
    }
  }

  Future<void> _deleteSelectedCategories() async {
    if (_selectedCategories.isEmpty) return;

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(
              "Bulk Delete Categories",
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
            ),
            content: Text(
              "Are you sure you want to delete ${_selectedCategories.length} categories? This action cannot be undone.",
              style: GoogleFonts.inter(color: Colors.grey.shade700),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  "Cancel",
                  style: GoogleFonts.inter(color: Colors.grey.shade600),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                ),
                child: Text(
                  "Delete All",
                  style: GoogleFonts.inter(color: Colors.white),
                ),
              ),
            ],
          ),
    );

    if (confirm != true) return;

    try {
      final db = FirebaseFirestore.instance;

      // Batch delete
      final batch = db.batch();
      for (String docId in _selectedCategories) {
        batch.delete(db.collection("store_product_categories").doc(docId));
      }
      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Selected categories deleted successfully."),
          ),
        );
        setState(() {
          _selectedCategories.clear();
        });
        _fetchCategories();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to delete categories: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_can(Perms.view)) {
      return const Center(child: Text("Access Denied"));
    }
    return Container(
      color: const Color(0xFFF8FAFC),
      child: Column(
        children: [
          // Header
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Manage Category",
                      style: GoogleFonts.inter(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Online Store / Manage Category",
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                if (_selectedCategories.isNotEmpty && _can(Perms.delete))
                  ElevatedButton.icon(
                    onPressed: _deleteSelectedCategories,
                    icon: const Icon(Icons.delete_outline, size: 20),
                    label: Text(
                      "Delete (${_selectedCategories.length})",
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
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
                if (_selectedCategories.isNotEmpty && _can(Perms.delete))
                  const SizedBox(width: 12),
                if (_can(Perms.create))
                  ElevatedButton.icon(
                    onPressed: _showCreateCategoryDialog,
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: Text(
                      "Create Category",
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
          ),
          // Body
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatsRow(),
                    const SizedBox(height: 24),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_isLoading)
                            const Padding(
                              padding: EdgeInsets.all(32.0),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFFFFC107),
                                ),
                              ),
                            )
                          else if (_categories.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(32.0),
                              child: Center(
                                child: Text(
                                  "No categories found.",
                                  style: GoogleFonts.inter(
                                    color: const Color(0xFF64748B),
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            )
                          else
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
                                        minWidth: constraints.maxWidth,
                                      ),
                                      child: DataTable(
                                        onSelectAll: (selected) {
                                          if (selected != null) {
                                            setState(() {
                                              if (selected) {
                                                _selectedCategories.addAll(
                                                  _categories.map((e) => e.id),
                                                );
                                              } else {
                                                _selectedCategories.clear();
                                              }
                                            });
                                          }
                                        },
                                        headingRowColor:
                                            MaterialStateProperty.all(
                                              const Color(0xFFF8FAFC),
                                            ),
                                        columns: [
                                          DataColumn(
                                            label: Text(
                                              "Name",
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.bold,
                                                color: const Color(0xFF475569),
                                              ),
                                            ),
                                          ),
                                          DataColumn(
                                            label: Text(
                                              "Created At",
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
                                            _categories.map((doc) {
                                              final data =
                                                  doc.data()
                                                      as Map<String, dynamic>;
                                              String dateStr = "-";
                                              if (data['createdAt'] != null) {
                                                dateStr = DateFormat(
                                                  'dd MMM yyyy, hh:mm a',
                                                ).format(
                                                  (data['createdAt']
                                                          as Timestamp)
                                                      .toDate(),
                                                );
                                              }
                                              return DataRow(
                                                selected: _selectedCategories
                                                    .contains(doc.id),
                                                onSelectChanged: (selected) {
                                                  if (selected != null) {
                                                    setState(() {
                                                      if (selected) {
                                                        _selectedCategories.add(
                                                          doc.id,
                                                        );
                                                      } else {
                                                        _selectedCategories
                                                            .remove(doc.id);
                                                      }
                                                    });
                                                  }
                                                },
                                                cells: [
                                                  DataCell(
                                                    Text(
                                                      data['name'] ?? '',
                                                      style: GoogleFonts.inter(
                                                        color: const Color(
                                                          0xFF1E293B,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Text(
                                                      dateStr,
                                                      style: GoogleFonts.inter(
                                                        color: const Color(
                                                          0xFF64748B,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        if (_can(Perms.edit))
                                                          IconButton(
                                                            icon: const Icon(
                                                              Icons
                                                                  .edit_outlined,
                                                              size: 20,
                                                              color:
                                                                  Colors.blue,
                                                            ),
                                                            onPressed:
                                                                () =>
                                                                    _showEditCategoryDialog(
                                                                      doc,
                                                                    ),
                                                            tooltip: "Edit",
                                                          ),
                                                        if (_can(Perms.delete))
                                                          IconButton(
                                                            icon: const Icon(
                                                              Icons
                                                                  .delete_outline,
                                                              size: 20,
                                                              color: Colors.red,
                                                            ),
                                                            onPressed:
                                                                () =>
                                                                    _deleteCategory(
                                                                      doc,
                                                                    ),
                                                            tooltip: "Delete",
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
                          _buildPaginationFooter(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: _buildStatCard(
            "Total Categories",
            _totalCategories.toString(),
            Icons.category_outlined,
            const Color(0xFF3B82F6),
          ),
        ),
        const Expanded(flex: 3, child: SizedBox()),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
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
                      _fetchCategories();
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
                        ? () => _fetchCategories(isPrev: true)
                        : null,
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed:
                    _hasNextPage && !_isLoading
                        ? () => _fetchCategories(isNext: true)
                        : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CreateCategoryDialogWidget extends StatefulWidget {
  final VoidCallback onCreated;
  const _CreateCategoryDialogWidget({required this.onCreated});

  @override
  State<_CreateCategoryDialogWidget> createState() =>
      _CreateCategoryDialogWidgetState();
}

class _CreateCategoryDialogWidgetState
    extends State<_CreateCategoryDialogWidget> {
  int _selectedTab = 0; // 0 = Manual, 1 = Bulk Paste

  // Manual State
  final _formKey = GlobalKey<FormState>();
  String _categoryName = "";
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
      final query = await db.collection("store_product_categories").get();
      final existingCategories =
          query.docs
              .map((doc) => doc['name'].toString().toLowerCase().trim())
              .toSet();

      final lines = LineSplitter.split(pastedText).toList();

      int valid = 0;
      int dup = 0;
      int inv = 0;
      List<Map<String, dynamic>> preview = [];
      Set<String> processedNames = {};

      for (int i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trim().isEmpty) continue; // Ignore empty lines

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
        final docRef = db.collection("store_product_categories").doc();
        batch.set(docRef, {
          'name': name,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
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
    widget.onCreated();
  }

  Future<void> _saveManual() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    // Enforce title case formatting as fallback
    _categoryName = _categoryName
        .split(' ')
        .map(
          (w) =>
              w.isEmpty
                  ? ''
                  : w[0].toUpperCase() + w.substring(1).toLowerCase(),
        )
        .join(' ');

    setState(() => _isSaving = true);

    try {
      final db = FirebaseFirestore.instance;
      final duplicateCheck =
          await db.collection("store_product_categories").get();
      bool exists = duplicateCheck.docs.any(
        (doc) =>
            doc['name'].toString().toLowerCase() == _categoryName.toLowerCase(),
      );

      if (exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("This category already exists.")),
        );
        setState(() => _isSaving = false);
        return;
      }

      await db.collection("store_product_categories").add({
        'name': _categoryName,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Category created successfully!")),
        );
        Navigator.pop(context);
        widget.onCreated();
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 600,
        height: _selectedTab == 1 ? 600 : null,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Create Category",
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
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
                  ? const Color(0xFF3B82F6).withOpacity(0.1)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color:
                isSelected ? const Color(0xFF3B82F6) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          title,
          style: GoogleFonts.inter(
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color:
                isSelected ? const Color(0xFF3B82F6) : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildManualTab() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Category Name *",
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: const Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            textCapitalization: TextCapitalization.words,
            inputFormatters: [TitleCaseTextInputFormatter()],
            decoration: InputDecoration(
              hintText: "Enter category name",
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: Color(0xFF3B82F6),
                  width: 1.5,
                ),
              ),
            ),
            validator: (val) {
              if (val == null || val.trim().isEmpty) return "Required";
              return null;
            },
            onSaved: (val) => _categoryName = val!.trim(),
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
                  backgroundColor: const Color(0xFFFFC107),
                  foregroundColor: const Color(0xFF1E293B),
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
                            color: Color(0xFF1E293B),
                          ),
                        )
                        : Text(
                          "Save",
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
                        "Paste category names here...\n\nExample:\nMobiles\nSmartphones\nLaptops\nMen's Clothing",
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
                        color: Color(0xFF3B82F6),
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
                  backgroundColor: const Color(0xFFFFC107),
                  foregroundColor: const Color(0xFF1E293B),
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

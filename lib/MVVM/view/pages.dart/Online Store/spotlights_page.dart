import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:swiftclean_admin/MVVM/model/models/admin_model.dart';
import 'package:swiftclean_admin/MVVM/utils/rbac_session.dart';
import 'package:swiftclean_admin/MVVM/model/models/spotlight_model.dart';
import 'package:swiftclean_admin/MVVM/view/pages.dart/Online%20Store/spotlight_form_dialog.dart';

class SpotlightsPage extends StatefulWidget {
  const SpotlightsPage({super.key});

  @override
  State<SpotlightsPage> createState() => _SpotlightsPageState();
}

class _SpotlightsPageState extends State<SpotlightsPage> {
  final ScrollController _horizontalScrollController = ScrollController();
  final ScrollController _verticalScrollController = ScrollController();
  final _session = RbacSession();

  int _pageSize = 10;
  int _currentPage = 1;
  List<DocumentSnapshot> _pageCursors = [];
  DocumentSnapshot? _lastDocument;
  bool _hasNextPage = true;
  bool _isLoading = true;
  List<DocumentSnapshot> _spotlights = [];
  int _totalSpotlights = 0;

  bool _can(String action) {
    return _session.hasPermission(Modules.spotlights, action);
  }

  @override
  void initState() {
    super.initState();
    _fetchSpotlights();
  }

  Future<void> _fetchSpotlights({
    bool isNext = false,
    bool isPrev = false,
  }) async {
    setState(() => _isLoading = true);
    try {
      final totalQuery =
          await FirebaseFirestore.instance
              .collection("spotlights")
              .count()
              .get();
      int totalCount = totalQuery.count ?? 0;

      Query query = FirebaseFirestore.instance
          .collection("spotlights")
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
          _spotlights = snapshot.docs;
          _totalSpotlights = totalCount;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Error fetching spotlights: $e");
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

  void _showSpotlightDialog({DocumentSnapshot? doc}) {
    SpotlightModel? existingModel;
    if (doc != null) {
      existingModel = SpotlightModel.fromFirestore(doc);
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => SpotlightFormDialog(
            existingSpotlight: existingModel,
            onSave: (spotlight) async {
              try {
                final collection = FirebaseFirestore.instance.collection(
                  "spotlights",
                );
                if (doc != null) {
                  await collection.doc(doc.id).update(spotlight.toFirestore());
                } else {
                  await collection.add(spotlight.toFirestore());
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Spotlight saved successfully!"),
                    ),
                  );
                  Navigator.pop(context);
                  _fetchSpotlights();
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text("Error: $e")));
                }
              }
            },
          ),
    );
  }

  Future<void> _deleteSpotlight(DocumentSnapshot doc) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(
              "Delete Spotlight",
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
            ),
            content: Text(
              "Are you sure you want to delete '${doc['title']}'? This action cannot be undone.",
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
          .collection("spotlights")
          .doc(doc.id)
          .delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Spotlight deleted successfully.")),
        );
        _fetchSpotlights();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to delete spotlight: $e")),
        );
      }
    }
  }

  Future<void> _toggleStatus(DocumentSnapshot doc, bool newValue) async {
    try {
      await FirebaseFirestore.instance
          .collection("spotlights")
          .doc(doc.id)
          .update({'isActive': newValue});
      _fetchSpotlights();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error updating status: $e")));
    }
  }

  void _showTargetsList(BuildContext context, SpotlightModel spotlight) {
    if (spotlight.targetIds.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            "Targeted ${spotlight.campaignType.name}s",
            style: GoogleFonts.inter(fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 400,
            height: 300,
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _fetchTargetsData(spotlight),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError || !snapshot.hasData) {
                  return const Center(child: Text("Failed to load targets."));
                }
                final items = snapshot.data!;
                if (items.isEmpty) {
                  return const Center(child: Text("No targets found."));
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ListTile(
                      leading:
                          item['image'] != null &&
                                  item['image'].toString().isNotEmpty
                              ? ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: Image.network(
                                  item['image'],
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                ),
                              )
                              : Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Icon(
                                  Icons.image,
                                  color: Colors.grey,
                                ),
                              ),
                      title: Text(
                        item['name'] ?? 'Unknown',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                      subtitle: item['subtitleWidget'] as Widget? ??
                          Text(
                            item['subtitle'] ?? '',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Close", style: GoogleFonts.inter()),
            ),
          ],
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _fetchTargetsData(
    SpotlightModel spotlight,
  ) async {
    List<Map<String, dynamic>> results = [];
    String collectionName = "";
    String nameField = "";
    String imageField = "";

    if (spotlight.campaignType == CampaignType.product) {
      collectionName = 'store_products';
    } else if (spotlight.campaignType == CampaignType.service) {
      collectionName = 'services';
    } else {
      collectionName = 'store_product_categories';
    }

    for (var i = 0; i < spotlight.targetIds.length; i += 10) {
      final end =
          (i + 10 < spotlight.targetIds.length)
              ? i + 10
              : spotlight.targetIds.length;
      final chunk = spotlight.targetIds.sublist(i, end);

      final snap =
          await FirebaseFirestore.instance
              .collection(collectionName)
              .where(FieldPath.documentId, whereIn: chunk)
              .get();

      for (var doc in snap.docs) {
        final data = doc.data() as Map<String, dynamic>;

        String name = "";
        String? img;
        String subtitle = "";
        Widget? subtitleWidget;

        if (spotlight.campaignType == CampaignType.product) {
          name = data['productName'] ?? 'Unknown Product';
          img = data['imageUrl'];
          String brand = data['brand']?.toString() ?? "";
          String category = data['category']?.toString() ?? "";
          String price = data['price']?.toString() ?? "0";
          
          subtitleWidget = RichText(
            text: TextSpan(
              style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF64748B)),
              children: [
                TextSpan(text: "₹$price | "),
                if (brand.isNotEmpty) ...[
                  TextSpan(text: brand, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFF59E0B))),
                  const TextSpan(text: " | "),
                ],
                TextSpan(text: category),
              ],
            ),
          );
        } else if (spotlight.campaignType == CampaignType.service) {
          name = data['service_name'] ?? 'Unknown Service';
          img = data['image'] ?? data['imageUrl'];
          subtitle = data['category'] ?? '';
        } else {
          name = data['title'] ?? data['name'] ?? 'Unknown Category';
          img = data['image'] ?? data['imageUrl'];
          subtitle = data['status'] ?? 'Active';
        }

        results.add({
          'id': doc.id,
          'name': name,
          'image': img,
          'subtitle': subtitle,
          'subtitleWidget': subtitleWidget,
        });
      }
    }

    return results;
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
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Spotlights",
                      style: GoogleFonts.inter(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Online Store / Spotlights Campaigns",
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                if (_can(Perms.create))
                  ElevatedButton.icon(
                    onPressed: () => _showSpotlightDialog(),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: Text(
                      "Create Spotlight",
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
                          else if (_spotlights.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(32.0),
                              child: Center(
                                child: Text(
                                  "No spotlights found.",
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
                                        headingRowColor:
                                            MaterialStateProperty.all(
                                              const Color(0xFFF8FAFC),
                                            ),
                                        columns: [
                                          DataColumn(
                                            label: Text(
                                              "Banner",
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          DataColumn(
                                            label: Text(
                                              "Title",
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          DataColumn(
                                            label: Text(
                                              "Type",
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          DataColumn(
                                            label: Text(
                                              "Target",
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          DataColumn(
                                            label: Text(
                                              "Status",
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          DataColumn(
                                            label: Text(
                                              "Created At",
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          DataColumn(
                                            label: Text(
                                              "Actions",
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                        rows:
                                            _spotlights.map((doc) {
                                              SpotlightModel spotlight =
                                                  SpotlightModel.fromFirestore(
                                                    doc,
                                                  );
                                              String dateStr = "-";
                                              dateStr = DateFormat(
                                                'dd MMM yyyy, hh:mm a',
                                              ).format(spotlight.createdAt);
                                              bool isActive =
                                                  spotlight.isActive;
                                              return DataRow(
                                                cells: [
                                                  DataCell(
                                                    spotlight
                                                            .bannerImageUrl
                                                            .isNotEmpty
                                                        ? ClipRRect(
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                4,
                                                              ),
                                                          child: Image.network(
                                                            spotlight
                                                                .bannerImageUrl,
                                                            width: 60,
                                                            height: 40,
                                                            fit: BoxFit.cover,
                                                          ),
                                                        )
                                                        : Container(
                                                          width: 60,
                                                          height: 40,
                                                          decoration: BoxDecoration(
                                                            color:
                                                                Colors
                                                                    .grey
                                                                    .shade200,
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  4,
                                                                ),
                                                          ),
                                                          child: const Icon(
                                                            Icons.image,
                                                            color: Colors.grey,
                                                            size: 20,
                                                          ),
                                                        ),
                                                  ),
                                                  DataCell(
                                                    Text(
                                                      spotlight.title,
                                                      style: GoogleFonts.inter(
                                                        color: const Color(
                                                          0xFF1E293B,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Text(
                                                      spotlight
                                                          .campaignType
                                                          .name
                                                          .toUpperCase(),
                                                      style: GoogleFonts.inter(
                                                        color: const Color(
                                                          0xFF475569,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    InkWell(
                                                      onTap:
                                                          () =>
                                                              _showTargetsList(
                                                                context,
                                                                spotlight,
                                                              ),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Text(
                                                            '${spotlight.targetIds.length} target(s)',
                                                            style: GoogleFonts.inter(
                                                              color:
                                                                  const Color(
                                                                    0xFF475569,
                                                                  ),
                                                            ),
                                                          ),
                                                          if (spotlight
                                                              .targetIds
                                                              .isNotEmpty) ...[
                                                            const SizedBox(
                                                              width: 4,
                                                            ),
                                                            const Icon(
                                                              Icons
                                                                  .keyboard_arrow_down,
                                                              size: 18,
                                                              color: Color(
                                                                0xFF475569,
                                                              ),
                                                            ),
                                                          ],
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Switch(
                                                      value: isActive,
                                                      onChanged:
                                                          _can(Perms.edit)
                                                              ? (val) =>
                                                                  _toggleStatus(
                                                                    doc,
                                                                    val,
                                                                  )
                                                              : null,
                                                      activeColor: const Color(
                                                        0xFFFFC107,
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Text(
                                                      dateStr,
                                                      style: GoogleFonts.inter(
                                                        color: const Color(
                                                          0xFF475569,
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
                                                              color: Color(
                                                                0xFF3B82F6,
                                                              ),
                                                              size: 20,
                                                            ),
                                                            tooltip: "Edit",
                                                            onPressed:
                                                                () =>
                                                                    _showSpotlightDialog(
                                                                      doc: doc,
                                                                    ),
                                                          ),
                                                        if (_can(Perms.delete))
                                                          IconButton(
                                                            icon: const Icon(
                                                              Icons
                                                                  .delete_outline,
                                                              color: Color(
                                                                0xFFEF4444,
                                                              ),
                                                              size: 20,
                                                            ),
                                                            tooltip: "Delete",
                                                            onPressed:
                                                                () =>
                                                                    _deleteSpotlight(
                                                                      doc,
                                                                    ),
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
                          const Divider(height: 1, color: Color(0xFFE2E8F0)),
                          _buildPagination(),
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
        _buildStatCard(
          "Total Spotlights",
          _totalSpotlights.toString(),
          Icons.stars_rounded,
          const Color(0xFF3B82F6),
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
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    color: const Color(0xFF64748B),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    color: const Color(0xFF1E293B),
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPagination() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            "Page $_currentPage",
            style: GoogleFonts.inter(
              color: const Color(0xFF64748B),
              fontSize: 14,
            ),
          ),
          Row(
            children: [
              OutlinedButton(
                onPressed:
                    _currentPage > 1
                        ? () => _fetchSpotlights(isPrev: true)
                        : null,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.chevron_left,
                      size: 16,
                      color: Color(0xFF475569),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      "Previous",
                      style: GoogleFonts.inter(color: const Color(0xFF475569)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed:
                    _hasNextPage ? () => _fetchSpotlights(isNext: true) : null,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      "Next",
                      style: GoogleFonts.inter(color: const Color(0xFF475569)),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: Color(0xFF475569),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

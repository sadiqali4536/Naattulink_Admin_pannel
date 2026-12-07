import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:swiftclean_admin/MVVM/model/models/admin_model.dart';
import 'package:swiftclean_admin/MVVM/utils/rbac_session.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:swiftclean_admin/core/config/api_config.dart';
import 'package:swiftclean_admin/core/imagekit/image_storage_type.dart';
import 'package:swiftclean_admin/services/imagekit_service.dart';

class Notifications extends StatefulWidget {
  const Notifications({super.key});

  @override
  State<Notifications> createState() => _NotificationsState();
}

class _NotificationsState extends State<Notifications> {
  String _searchQuery = '';
  String? _filterStatus;
  String? _filterChannel;
  Set<String> _selectedNotificationIds = {};
  int _currentPage = 1;
  int _itemsPerPage = 10;
  late Stream<QuerySnapshot> _notificationsStream;
  final _session = RbacSession();

  bool _can(String action) {
    return _session.hasPermission(Modules.notifications, action);
  }

  @override
  void initState() {
    super.initState();
    _notificationsStream =
        FirebaseFirestore.instance
            .collection('notifications')
            .orderBy('created_at', descending: true)
            .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: StreamBuilder<QuerySnapshot>(
        stream: _notificationsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Something went wrong'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: const Color(0xFFFFC107)),
            );
          }

          final allDocs = snapshot.data?.docs ?? [];

          var docs =
              allDocs.where((d) {
                final data = d.data() as Map<String, dynamic>;
                final title = data['title']?.toString().toLowerCase() ?? '';
                final message = data['message']?.toString().toLowerCase() ?? '';
                final status = data['status']?.toString().toLowerCase() ?? '';
                final channel =
                    data['notification_channel']?.toString().toLowerCase() ??
                    '';

                if (_searchQuery.isNotEmpty) {
                  final q = _searchQuery.toLowerCase();
                  if (!title.contains(q) && !message.contains(q)) return false;
                }
                if (_filterStatus != null &&
                    status != _filterStatus!.toLowerCase())
                  return false;
                if (_filterChannel != null &&
                    channel != _filterChannel!.toLowerCase())
                  return false;
                return true;
              }).toList();

          final sentCount =
              allDocs
                  .where(
                    (d) =>
                        (d.data() as Map)['status']?.toString().toLowerCase() ==
                        'sent',
                  )
                  .length;
          final scheduledCount =
              allDocs
                  .where(
                    (d) =>
                        (d.data() as Map)['status']?.toString().toLowerCase() ==
                        'scheduled',
                  )
                  .length;
          final failedCount =
              allDocs
                  .where(
                    (d) =>
                        (d.data() as Map)['status']?.toString().toLowerCase() ==
                        'failed',
                  )
                  .length;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 24),
                _buildStatsCards(
                  allDocs.length,
                  sentCount,
                  scheduledCount,
                  failedCount,
                ),
                const SizedBox(height: 24),
                _buildTableSection(docs),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Notifications',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Manage and send notifications to users.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
        Row(
          children: [
            if (_can('create'))
              ElevatedButton.icon(
                onPressed: () => _showNotificationDialog(initialTab: 0),
                icon: const Icon(Icons.add, color: Colors.black87, size: 20),
                label: const Text(
                  'Create Notification',
                  style: TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFC107),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  void _showNotificationDialog({
    int initialTab = 0,
    DocumentSnapshot? document,
  }) {
    showDialog(
      context: context,
      builder:
          (context) =>
              _NotificationDialog(initialTab: initialTab, document: document),
    );
  }

  Widget _buildStatsCards(int total, int sent, int scheduled, int failed) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            title: 'Total Notifications',
            value: total.toString(),
            icon: Icons.notifications,
            iconBgColor: Colors.blue.shade50,
            iconColor: Colors.blue,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            title: 'Sent',
            value: sent.toString(),
            icon: Icons.send,
            iconBgColor: Colors.green.shade50,
            iconColor: Colors.green,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            title: 'Scheduled',
            value: scheduled.toString(),
            icon: Icons.access_time,
            iconBgColor: Colors.orange.shade50,
            iconColor: Colors.orange,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            title: 'Failed',
            value: failed.toString(),
            icon: Icons.notifications_off,
            iconBgColor: Colors.red.shade50,
            iconColor: Colors.red,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: const Border(
          bottom: BorderSide(color: Colors.black12, width: 0.5),
          top: BorderSide(color: Colors.black12, width: 0.5),
          left: BorderSide(color: Colors.black12, width: 0.5),
          right: BorderSide(color: Colors.black12, width: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(5),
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
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableSection(List<QueryDocumentSnapshot> docs) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: const Border(
          bottom: BorderSide(color: Colors.black12, width: 0.5),
          top: BorderSide(color: Colors.black12, width: 0.5),
          left: BorderSide(color: Colors.black12, width: 0.5),
          right: BorderSide(color: Colors.black12, width: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildFilters(),
          const Divider(height: 1),
          if (_selectedNotificationIds.isNotEmpty) _buildBulkActions(),
          docs.isEmpty ? _buildEmptyState() : _buildDataTable(docs),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 56,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 16),
            const Text(
              'No notifications yet',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Click \'Create Notification\' to send your first one.',
              style: TextStyle(fontSize: 13, color: Colors.black38),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search by title or message...',
                hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
                prefixIcon: const Icon(Icons.search, color: Colors.black38),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.black12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.black12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 1,
            child: DropdownButtonFormField<String>(
              value: _filterChannel,
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.black12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.black12),
                ),
              ),
              hint: const Text('All Channels'),
              items:
                  ['push', 'in_app'].map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value == 'push' ? 'Push' : 'In-App'),
                    );
                  }).toList(),
              onChanged: (val) => setState(() => _filterChannel = val),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 1,
            child: DropdownButtonFormField<String>(
              value: _filterStatus,
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.black12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.black12),
                ),
              ),
              hint: const Text('All Status'),
              items:
                  ['sent', 'scheduled', 'failed'].map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value[0].toUpperCase() + value.substring(1)),
                    );
                  }).toList(),
              onChanged: (val) => setState(() => _filterStatus = val),
            ),
          ),
          const SizedBox(width: 16),
          OutlinedButton.icon(
            onPressed:
                () => setState(() {
                  _searchQuery = '';
                  _filterStatus = null;
                  _filterChannel = null;
                }),
            icon: const Icon(Icons.refresh, color: Colors.black54, size: 20),
            label: const Text('Reset', style: TextStyle(color: Colors.black54)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              side: const BorderSide(color: Colors.black12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulkActions() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        border: const Border(bottom: BorderSide(color: Colors.black12)),
      ),
      child: Row(
        children: [
          Text(
            '${_selectedNotificationIds.length} notifications selected',
            style: TextStyle(
              color: Colors.blue.shade700,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          if (_can('delete')) ...[
            TextButton.icon(
              onPressed: () {
                for (var id in _selectedNotificationIds) {
                  FirebaseFirestore.instance
                      .collection('notifications')
                      .doc(id)
                      .delete();
                }
                setState(() {
                  _selectedNotificationIds.clear();
                });
              },
              icon: const Icon(Icons.delete, color: Colors.red),
              label: const Text(
                'Delete Selected',
                style: TextStyle(color: Colors.red),
              ),
            ),
            const SizedBox(width: 8),
          ],
          IconButton(
            onPressed: () {
              setState(() {
                _selectedNotificationIds.clear();
              });
            },
            icon: const Icon(Icons.close),
            tooltip: 'Clear Selection',
          ),
        ],
      ),
    );
  }

  Widget _buildDataTable(List<QueryDocumentSnapshot> docs) {
    final int totalFiltered = docs.length;
    final int totalPages =
        totalFiltered == 0 ? 1 : (totalFiltered / _itemsPerPage).ceil();
    final int safeCurrentPage = _currentPage.clamp(1, totalPages);
    final int startIndex = (safeCurrentPage - 1) * _itemsPerPage;
    final int endIndex =
        (startIndex + _itemsPerPage) > totalFiltered
            ? totalFiltered
            : (startIndex + _itemsPerPage);
    final List<QueryDocumentSnapshot> pagedDocs =
        totalFiltered == 0 ? [] : docs.sublist(startIndex, endIndex);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
        headingRowColor: MaterialStateProperty.all(Colors.white),
        headingRowHeight: 48,
        headingTextStyle: GoogleFonts.inter(
          fontWeight: FontWeight.w600,
          color: const Color(0xFF64748B),
          fontSize: 14,
        ),
        dataRowMinHeight: 56,
        dataRowMaxHeight: 64,
        columnSpacing: 24,
        horizontalMargin: 24,
        dividerThickness: 1,
        columns: [
          DataColumn(
            label: SizedBox(
              width: 60,
              child: Checkbox(
                value:
                    docs.isNotEmpty &&
                    _selectedNotificationIds.length == docs.length,
                onChanged: (val) {
                  setState(() {
                    if (val == true) {
                      _selectedNotificationIds = docs.map((d) => d.id).toSet();
                    } else {
                      _selectedNotificationIds.clear();
                    }
                  });
                },
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                side: const BorderSide(color: Colors.black26),
              ),
            ),
          ),
          const DataColumn(label: SizedBox(width: 220, child: Text('Title'))),
          const DataColumn(label: SizedBox(width: 340, child: Text('Message'))),
          const DataColumn(label: SizedBox(width: 130, child: Text('Channel'))),
          const DataColumn(
            label: SizedBox(width: 150, child: Text('Audience')),
          ),
          const DataColumn(label: SizedBox(width: 160, child: Text('Sent On'))),
          const DataColumn(label: SizedBox(width: 110, child: Text('Status'))),
          const DataColumn(label: SizedBox(width: 100, child: Text('Actions'))),
        ],
        rows:
            pagedDocs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              String dateStr = 'N/A';
              if (data['created_at'] != null &&
                  data['created_at'] is Timestamp) {
                dateStr = DateFormat(
                  'dd MMM yyyy\nhh:mm a',
                ).format((data['created_at'] as Timestamp).toDate());
              }
              final channel =
                  data['notification_channel']?.toString() ?? 'push';
              final status = data['status']?.toString() ?? 'sent';

              return DataRow(
                cells: [
                  DataCell(
                    SizedBox(
                      width: 60,
                      child: Checkbox(
                        value: _selectedNotificationIds.contains(doc.id),
                        onChanged: (val) {
                          setState(() {
                            if (val == true) {
                              _selectedNotificationIds.add(doc.id);
                            } else {
                              _selectedNotificationIds.remove(doc.id);
                            }
                          });
                        },
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        side: const BorderSide(color: Colors.black26),
                      ),
                    ),
                  ),
                  DataCell(
                    SizedBox(
                      width: 220,
                      child: Row(
                        children: [
                          if ((data['image_url']?.toString().trim() ?? '')
                              .isNotEmpty) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: Image.network(
                                data['image_url'].toString().trim(),
                                width: 32,
                                height: 32,
                                fit: BoxFit.cover,
                                errorBuilder:
                                    (_, __, ___) => const SizedBox.shrink(),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              data['title']?.toString() ?? '',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: Colors.black87,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  DataCell(
                    SizedBox(
                      width: 340,
                      child: Text(
                        data['message']?.toString() ?? '',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  DataCell(
                    SizedBox(
                      width: 130,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _buildTypeBadge(
                          channel == 'push' ? 'Push' : 'In-App',
                        ),
                      ),
                    ),
                  ),
                  DataCell(
                    SizedBox(
                      width: 150,
                      child: Text(
                        data['audience']?.toString() ?? 'All Users',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                  DataCell(
                    SizedBox(
                      width: 160,
                      child: Text(
                        dateStr,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black87,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                  DataCell(
                    SizedBox(
                      width: 110,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _buildStatusBadge(
                          status[0].toUpperCase() + status.substring(1),
                        ),
                      ),
                    ),
                  ),
                  DataCell(
                    SizedBox(
                      width: 100,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_can('edit'))
                              IconButton(
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 20,
                                  color: Color(0xFF0F766E),
                                ),
                                tooltip: 'View Notification',
                                onPressed:
                                    () => _showNotificationDetailsDialog(data),
                              ),
                            IconButton(
                              icon: const Icon(
                                Icons.edit_outlined,
                                size: 20,
                                color: Colors.blueAccent,
                              ),
                              onPressed:
                                  () => _showNotificationDialog(document: doc),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                            if (_can('edit') && _can('delete'))
                              const SizedBox(width: 12),
                            if (_can('delete'))
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                  color: Colors.redAccent,
                                ),
                                onPressed: () async {
                                  await FirebaseFirestore.instance
                                      .collection('notifications')
                                      .doc(doc.id)
                                      .delete();
                                },
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
        const Divider(height: 1, color: Color(0xFFE2E8F0)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: _buildTableFooter(
            totalFiltered,
            safeCurrentPage,
            totalPages,
            startIndex,
            endIndex,
          ),
        ),
      ],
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
            ? "Showing 0 to 0 of 0 notifications"
            : "Showing ${startIndex + 1} to $endIndex of $totalFiltered notifications";

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 8,
      children: [
        Text(
          showingText,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: const Color(0xFF64748B),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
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
                  DropdownMenuItem(value: 50, child: Text("50 / page")),
                  DropdownMenuItem(value: 100, child: Text("100 / page")),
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
        ),
      ],
    );
  }

  Widget _buildTypeBadge(String type) {
    Color bgColor;
    Color textColor;

    switch (type) {
      case 'Bus':
        bgColor = Colors.blue.shade50;
        textColor = Colors.blue.shade700;
        break;
      case 'Taxi':
        bgColor = Colors.purple.shade50;
        textColor = Colors.purple.shade700;
        break;
      case 'Promotion':
        bgColor = Colors.green.shade50;
        textColor = Colors.green.shade700;
        break;
      case 'System':
        bgColor = Colors.grey.shade200;
        textColor = Colors.black54;
        break;
      case 'Update':
        bgColor = Colors.blue.shade50;
        textColor = Colors.blue.shade700;
        break;
      case 'Transaction':
        bgColor = Colors.orange.shade50;
        textColor = Colors.orange.shade700;
        break;
      case 'Alert':
        bgColor = Colors.red.shade50;
        textColor = Colors.red.shade700;
        break;
      default:
        bgColor = Colors.grey.shade200;
        textColor = Colors.black54;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        type,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bgColor;
    Color textColor;

    switch (status) {
      case 'Sent':
        bgColor = Colors.green.shade50;
        textColor = Colors.green.shade700;
        break;
      case 'Scheduled':
        bgColor = Colors.orange.shade50;
        textColor = Colors.orange.shade700;
        break;
      case 'Failed':
        bgColor = Colors.red.shade50;
        textColor = Colors.red.shade700;
        break;
      default:
        bgColor = Colors.grey.shade200;
        textColor = Colors.black54;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _showNotificationDetailsDialog(Map<String, dynamic> data) {
    final title = data['title']?.toString() ?? 'Notification';
    final message = data['message']?.toString() ?? '';
    final imageUrl = (data['image_url'] ?? '').toString().trim();
    final audience = data['audience']?.toString() ?? '';
    final status = data['status']?.toString() ?? '';

    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (imageUrl.isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          imageUrl,
                          width: double.infinity,
                          height: 220,
                          fit: BoxFit.cover,
                          errorBuilder:
                              (_, __, ___) => Container(
                                height: 120,
                                alignment: Alignment.center,
                                color: Colors.grey.shade100,
                                child: const Text('Unable to load image'),
                              ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    Text(
                      message,
                      style: const TextStyle(fontSize: 14, height: 1.4),
                    ),
                    if (audience.isNotEmpty || status.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Audience: $audience   •   Status: $status',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  Widget _buildPagination() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Showing 1 to 8 of 256 entries',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          Row(
            children: [
              _buildPageButton(Icons.chevron_left, false),
              const SizedBox(width: 8),
              _buildPageNumber('1', true),
              const SizedBox(width: 8),
              _buildPageNumber('2', false),
              const SizedBox(width: 8),
              _buildPageNumber('3', false),
              const SizedBox(width: 8),
              const Text('...', style: TextStyle(color: Colors.grey)),
              const SizedBox(width: 8),
              _buildPageNumber('32', false),
              const SizedBox(width: 8),
              _buildPageButton(Icons.chevron_right, false),
              const SizedBox(width: 16),
              Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: const [
                    Text(
                      '10 / page',
                      style: TextStyle(fontSize: 13, color: Colors.black87),
                    ),
                    SizedBox(width: 8),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 16,
                      color: Colors.black54,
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

  Widget _buildPageNumber(String number, bool isActive) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFFFFC107) : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        number,
        style: TextStyle(
          color: isActive ? Colors.black87 : Colors.black54,
          fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildPageButton(IconData icon, bool isDisabled) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Icon(
        icon,
        size: 16,
        color: isDisabled ? Colors.black26 : Colors.black54,
      ),
    );
  }
}

// _NotificationDialog - Push & In-App notification sender
class _NotificationDialog extends StatefulWidget {
  final int initialTab;
  final DocumentSnapshot? document;
  const _NotificationDialog({this.initialTab = 0, this.document});

  @override
  State<_NotificationDialog> createState() => _NotificationDialogState();
}

class _NotificationDialogState extends State<_NotificationDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  String _selectedAudience = 'All Users';
  bool _isSending = false;

  // Push extras
  final _imageUrlController = TextEditingController();
  final _deepLinkController = TextEditingController();
  String _selectedPriority = 'High';
  bool _isUploadingImage = false;
  String? _uploadedImageFileId;
  bool _imageOwnedByNotification = false;

  // In-App extras
  String _selectedType = 'Info';
  String _selectedColor = 'Blue';
  bool _showIcon = true;
  bool _isDismissible = true;

  List<String> _deepLinkOptions = [];

  String _sanitizeSlug(String title) {
    return '/' +
        title
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9\s-]'), '') // Remove punctuation
            .trim()
            .replaceAll(
              RegExp(r'\s+'),
              '-',
            ); // Replace spaces with single hyphen
  }

  Future<void> _fetchCategories() async {
    try {
      final snap =
          await FirebaseFirestore.instance.collection('categories').get();
      final slugs =
          snap.docs
              .map((doc) {
                final title = doc.data()['title'] ?? doc.data()['name'] ?? '';
                return _sanitizeSlug(title.toString());
              })
              .where((s) => s != '/')
              .toList();

      if (mounted) {
        setState(() {
          _deepLinkOptions = slugs.toSet().toList();
        });
      }
    } catch (e) {
      debugPrint("Failed to fetch categories for deep links: $e");
    }
  }

  final List<String> _audiences = [
    'All Users',
    'Taxi Drivers',
    'Truck / JCB Drivers',
    'Bus Users',
    'Healthcare Providers',
    'Business Owners',
    'Workers',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab,
    );

    _fetchCategories();

    if (widget.document != null) {
      final data = widget.document!.data() as Map<String, dynamic>;
      _titleController.text = data['title']?.toString() ?? '';
      _messageController.text = data['message']?.toString() ?? '';
      _selectedAudience = data['audience']?.toString() ?? 'All Users';
      _imageUrlController.text = data['image_url']?.toString() ?? '';
      _deepLinkController.text = data['deep_link']?.toString() ?? '';
      _selectedPriority = data['priority']?.toString() ?? 'High';
      _selectedType = data['notification_type']?.toString() ?? 'Info';
      _selectedColor = data['accent_color']?.toString() ?? 'Blue';
      _showIcon = data['show_icon'] ?? true;
      _isDismissible = data['is_dismissible'] ?? true;
      if (data['notification_channel'] == 'in_app') {
        _tabController.index = 1;
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleController.dispose();
    _messageController.dispose();
    _imageUrlController.dispose();
    _deepLinkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 580,
        constraints: const BoxConstraints(maxHeight: 680),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // â”€â”€ Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1E293B), Color(0xFF334155)],
                ),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.notifications_active_rounded,
                    color: Color(0xFFFFC107),
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Send Notification',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.pop(context),
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
            // â”€â”€ Tabs
            Container(
              color: const Color(0xFFF1F5F9),
              child: TabBar(
                controller: _tabController,
                labelColor: const Color(0xFF1E293B),
                unselectedLabelColor: Colors.grey,
                indicatorColor: const Color(0xFFFFC107),
                indicatorWeight: 3,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
                tabs: const [
                  Tab(
                    icon: Icon(Icons.notifications_rounded, size: 18),
                    text: 'Push Notification',
                  ),
                  Tab(
                    icon: Icon(Icons.campaign_rounded, size: 18),
                    text: 'In-App Notification',
                  ),
                ],
              ),
            ),
            // â”€â”€ Content
            Flexible(
              child: TabBarView(
                controller: _tabController,
                children: [_buildPushTab(), _buildInAppTab()],
              ),
            ),
            // â”€â”€ Footer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: const BoxDecoration(
                color: Color(0xFFF8F9FA),
                border: Border(top: BorderSide(color: Colors.black12)),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _isSending ? null : _send,
                    icon:
                        _isSending
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.black87,
                                ),
                              ),
                            )
                            : const Icon(
                              Icons.send_rounded,
                              size: 18,
                              color: Colors.black87,
                            ),
                    label: Text(
                      _isSending ? 'Sending...' : 'Send Now',
                      style: const TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFC107),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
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

  Widget _buildPushTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoBanner(
            icon: Icons.phone_android_rounded,
            color: const Color(0xFF3B82F6),
            text:
                "Push notifications are delivered to users' devices even when the app is closed.",
          ),
          const SizedBox(height: 20),
          _buildSectionLabel('NOTIFICATION CONTENT'),
          _buildField(
            'Title *',
            _titleController,
            hint: 'e.g. New Feature Available!',
          ),
          _buildField(
            'Message *',
            _messageController,
            hint: 'Write your notification message here...',
            maxLines: 3,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _buildField(
                  'Image URL (optional)',
                  _imageUrlController,
                  hint: 'https://ik.imagekit.io/...',
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: ElevatedButton.icon(
                  onPressed: _isUploadingImage ? null : _pickAndUploadImage,
                  icon:
                      _isUploadingImage
                          ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : const Icon(Icons.cloud_upload_outlined, size: 16),
                  label: Text(_isUploadingImage ? 'Uploading...' : 'Upload'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
          _buildDeepLinkField(
            'Deep Link (optional)',
            _deepLinkController,
            hint: 'e.g. /bus',
          ),
          const SizedBox(height: 4),
          _buildSectionLabel('DELIVERY SETTINGS'),
          _buildDropdown(
            'Target Audience',
            _selectedAudience,
            _audiences,
            (val) => setState(() => _selectedAudience = val!),
          ),
          _buildDropdown(
            'Priority',
            _selectedPriority,
            ['High', 'Normal', 'Low'],
            (val) => setState(() => _selectedPriority = val!),
          ),
        ],
      ),
    );
  }

  Widget _buildInAppTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoBanner(
            icon: Icons.mark_chat_unread_rounded,
            color: const Color(0xFF8B5CF6),
            text:
                'In-app notifications appear as banners inside the app while users are active.',
          ),
          const SizedBox(height: 20),
          _buildSectionLabel('NOTIFICATION CONTENT'),
          _buildField(
            'Title *',
            _titleController,
            hint: 'e.g. Important Update',
          ),
          _buildField(
            'Message *',
            _messageController,
            hint: 'Write your notification message here...',
            maxLines: 3,
          ),
          const SizedBox(height: 4),
          _buildSectionLabel('DISPLAY SETTINGS'),
          _buildDropdown(
            'Target Audience',
            _selectedAudience,
            _audiences,
            (val) => setState(() => _selectedAudience = val!),
          ),
          _buildDropdown(
            'Notification Type',
            _selectedType,
            ['Info', 'Success', 'Warning', 'Error'],
            (val) => setState(() => _selectedType = val!),
          ),
          _buildDropdown(
            'Accent Color',
            _selectedColor,
            ['Blue', 'Green', 'Orange', 'Red', 'Purple'],
            (val) => setState(() => _selectedColor = val!),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildToggleRow(
                  label: 'Show Icon',
                  value: _showIcon,
                  onChanged: (val) => setState(() => _showIcon = val),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildToggleRow(
                  label: 'Dismissible',
                  value: _isDismissible,
                  onChanged: (val) => setState(() => _isDismissible = val),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBanner({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: TextStyle(color: color, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.black45,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController controller, {
    String? hint,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF374151),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            maxLines: maxLines,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.black12),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.black12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: Color(0xFFFFC107),
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeepLinkField(
    String label,
    TextEditingController controller, {
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF374151),
            ),
          ),
          const SizedBox(height: 6),
          RawAutocomplete<String>(
            textEditingController: controller,
            focusNode: FocusNode(),
            optionsBuilder: (TextEditingValue textEditingValue) {
              if (!textEditingValue.text.startsWith('/')) {
                return const Iterable<String>.empty();
              }
              final query = textEditingValue.text.toLowerCase();
              return _deepLinkOptions.where((option) {
                return option.toLowerCase().contains(query);
              });
            },
            fieldViewBuilder: (
              context,
              fieldTextEditingController,
              fieldFocusNode,
              onFieldSubmitted,
            ) {
              return TextField(
                controller: fieldTextEditingController,
                focusNode: fieldFocusNode,
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: const TextStyle(
                    color: Colors.black38,
                    fontSize: 13,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.black12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.black12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(
                      color: Color(0xFFFFC107),
                      width: 1.5,
                    ),
                  ),
                ),
              );
            },
            optionsViewBuilder: (context, onSelected, options) {
              return Align(
                alignment: Alignment.topLeft,
                child: Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 300,
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: options.length,
                      itemBuilder: (context, index) {
                        final option = options.elementAt(index);
                        return Builder(
                          builder: (context) {
                            final bool highlight =
                                AutocompleteHighlightedOption.of(context) ==
                                index;
                            return InkWell(
                              onTap: () => onSelected(option),
                              child: Container(
                                color:
                                    highlight
                                        ? Colors.grey[200]
                                        : Colors.transparent,
                                padding: const EdgeInsets.all(12),
                                child: Text(option),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    String value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF374151),
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: value,
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.black12),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.black12),
              ),
            ),
            items:
                items
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(e, style: const TextStyle(fontSize: 13)),
                      ),
                    )
                    .toList(),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildToggleRow({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
          Transform.scale(
            scale: 0.8,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeColor: const Color(0xFFFFC107),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      if (file.bytes == null) return;

      setState(() => _isUploadingImage = true);
      final uploadRes = await ImageKitService().uploadImage(
        storageType: ImageStorageType.banners,
        imageBytes: file.bytes!,
        fileName: 'notif_${DateTime.now().millisecondsSinceEpoch}_${file.name}',
      );
      if (mounted) {
        setState(() {
          _imageUrlController.text = uploadRes.imageUrl;
          _uploadedImageFileId = uploadRes.imageFileId;
          _imageOwnedByNotification = true;
          _isUploadingImage = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingImage = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Image upload failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _send() async {
    if (_titleController.text.trim().isEmpty ||
        _messageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in the Title and Message fields.'),
        ),
      );
      return;
    }
    setState(() => _isSending = true);

    final bool isPush = _tabController.index == 0;

    // Map UI audience string to backend keys
    String backendAudience = 'all_users';
    if (_selectedAudience == 'Workers') {
      backendAudience = 'all_workers';
    } else if (_selectedAudience == 'Taxi Drivers' ||
        _selectedAudience == 'Truck / JCB Drivers') {
      backendAudience = 'all_drivers';
    } else if (_selectedAudience != 'All Users') {
      backendAudience = 'all';
    }

    final Map<String, dynamic> data = {
      'title': _titleController.text.trim(),
      'message': _messageController.text.trim(),
      'audience': backendAudience,
      'notification_channel': isPush ? 'push' : 'in_app',
      'status': 'pending',
      'created_at': FieldValue.serverTimestamp(),
    };

    if (isPush) {
      data['image_url'] = _imageUrlController.text.trim();
      if (_uploadedImageFileId != null && _uploadedImageFileId!.isNotEmpty) {
        data['image_file_id'] = _uploadedImageFileId;
        data['image_owned_by_notification'] = _imageOwnedByNotification;
      }
      data['deep_link'] = _deepLinkController.text.trim();
      data['priority'] = _selectedPriority;
    } else {
      data['notification_type'] = _selectedType;
      data['accent_color'] = _selectedColor;
      data['show_icon'] = _showIcon;
      data['is_dismissible'] = _isDismissible;
    }

    try {
      String notificationId;
      if (widget.document != null) {
        notificationId = widget.document!.id;
        await FirebaseFirestore.instance
            .collection('notifications')
            .doc(notificationId)
            .update(data);
      } else {
        final docRef = await FirebaseFirestore.instance
            .collection('notifications')
            .add(data);
        notificationId = docRef.id;
      }

      if (isPush) {
        final user = FirebaseAuth.instance.currentUser;
        final idToken = await user?.getIdToken();

        if (idToken != null) {
          final apiUrl = ApiConfig.notificationApiUrl;

          final response = await http.post(
            Uri.parse(apiUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode({'notificationId': notificationId}),
          );

          if (response.statusCode != 200) {
            String errMsg = 'Push delivery failed (${response.statusCode})';
            try {
              final errJson = jsonDecode(response.body);
              if (errJson is Map && errJson['message'] != null) {
                errMsg = errJson['message'].toString();
              }
            } catch (_) {}
            if (mounted) {
              setState(() => _isSending = false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Saved in-app, but push failed: $errMsg'),
                  backgroundColor: Colors.red,
                ),
              );
            }
            return;
          }
        }
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification queued successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }
}

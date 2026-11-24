import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class AdminSellerApprovalScreen extends StatefulWidget {
  const AdminSellerApprovalScreen({Key? key}) : super(key: key);

  @override
  State<AdminSellerApprovalScreen> createState() =>
      _AdminSellerApprovalScreenState();
}

class _AdminSellerApprovalScreenState extends State<AdminSellerApprovalScreen> {
  String searchQuery = '';
  String statusFilter = 'All Status';
  String categoryFilter = 'All Categories';

  late final Stream<QuerySnapshot> _sellersStream;
  late final Stream<QuerySnapshot> _categoriesStream;

  @override
  void initState() {
    super.initState();
    _sellersStream =
        FirebaseFirestore.instance
            .collection('sellers')
            .orderBy('createdAt', descending: true)
            .snapshots();
    _categoriesStream =
        FirebaseFirestore.instance
            .collection('store_product_categories')
            .snapshots();
  }

  String _formatDate(DateTime dt) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final m = months[dt.month - 1];
    final d = dt.day.toString().padLeft(2, '0');
    final y = dt.year;
    int hr = dt.hour;
    final min = dt.minute.toString().padLeft(2, '0');
    final ampm = hr >= 12 ? 'PM' : 'AM';
    if (hr > 12) hr -= 12;
    if (hr == 0) hr = 12;
    return '$m $d, $y\n$hr:$min $ampm';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FE),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: _sellersStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text("Error: ${snapshot.error}"));
            }

            final docs = snapshot.data?.docs ?? [];

            int totalRequests = docs.length;
            int approved =
                docs
                    .where(
                      (d) =>
                          (d.data()
                              as Map<String, dynamic>)['registrationStatus'] ==
                          'approved',
                    )
                    .length;
            int rejected =
                docs
                    .where(
                      (d) =>
                          (d.data()
                              as Map<String, dynamic>)['registrationStatus'] ==
                          'rejected',
                    )
                    .length;
            int pending =
                docs
                    .where(
                      (d) =>
                          (d.data()
                              as Map<String, dynamic>)['registrationStatus'] ==
                          'pending_verification',
                    )
                    .length;

            // Filter docs for table based on filters
            var filteredDocs =
                docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  bool matchesSearch = true;
                  if (searchQuery.isNotEmpty) {
                    final name =
                        (data['sellerName'] ?? data['fullName'] ?? '')
                            .toString()
                            .toLowerCase();
                    final store =
                        (data['storeName'] ?? '').toString().toLowerCase();
                    final phone =
                        (data['phone'] ?? data['phoneNumber'] ?? '')
                            .toString()
                            .toLowerCase();
                    final uid =
                        (data['uid'] ?? doc.id).toString().toLowerCase();

                    matchesSearch =
                        name.contains(searchQuery.toLowerCase()) ||
                        store.contains(searchQuery.toLowerCase()) ||
                        phone.contains(searchQuery.toLowerCase()) ||
                        uid.contains(searchQuery.toLowerCase());
                  }

                  bool matchesCategory = true;
                  if (categoryFilter != 'All Categories' &&
                      categoryFilter != 'Loading...') {
                    final cat = (data['category'] ?? '').toString();
                    if (cat != categoryFilter) {
                      matchesCategory = false;
                    }
                  }

                  bool matchesStatus = true;
                  if (statusFilter != 'All Status') {
                    if (statusFilter == 'Pending' &&
                        data['registrationStatus'] != 'pending_verification')
                      matchesStatus = false;
                    if (statusFilter == 'Approved' &&
                        data['registrationStatus'] != 'approved')
                      matchesStatus = false;
                    if (statusFilter == 'Rejected' &&
                        data['registrationStatus'] != 'rejected')
                      matchesStatus = false;
                    if (statusFilter == 'Banned' &&
                        data['registrationStatus'] != 'banned')
                      matchesStatus = false;
                  }

                  return matchesSearch && matchesCategory && matchesStatus;
                }).toList();

            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderRow(pending),
                  const SizedBox(height: 24),
                  _buildStatsRow(totalRequests, approved, rejected, pending),
                  const SizedBox(height: 24),
                  _buildTableSection(filteredDocs),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeaderRow(int pendingCount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Pending Seller Approvals",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1B254B),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "Review and approve new seller registration requests.",
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.withOpacity(0.1)),
          ),
          child: Row(
            children: [
              Icon(Icons.verified_user_outlined, color: Colors.blue[700]),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Total Pending Approvals",
                    style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                  ),
                  Text(
                    pendingCount.toString(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1B254B),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsRow(int total, int approved, int rejected, int pending) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            "Total Requests",
            total.toString(),
            Icons.person_outline,
            Colors.blue,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            "Approved",
            approved.toString(),
            Icons.check_circle_outline,
            Colors.green,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            "Rejected",
            rejected.toString(),
            Icons.cancel_outlined,
            Colors.red,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            "Pending",
            pending.toString(),
            Icons.access_time,
            Colors.orange,
          ),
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.05),
            spreadRadius: 2,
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
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B254B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTableSection(List<QueryDocumentSnapshot> docs) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.05),
            spreadRadius: 2,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Filter Row
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    onChanged: (val) => setState(() => searchQuery = val),
                    decoration: InputDecoration(
                      hintText: "Search by name, phone or business...",
                      hintStyle: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[200]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[200]!),
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                _buildDropdownFilter(
                  statusFilter,
                  ['All Status', 'Pending', 'Approved', 'Rejected', 'Banned'],
                  (val) {
                    setState(() => statusFilter = val!);
                  },
                ),
                const SizedBox(width: 16),
                StreamBuilder<QuerySnapshot>(
                  stream: _categoriesStream,
                  builder: (context, snapshot) {
                    List<String> categories = ['All Categories'];
                    if (snapshot.hasData) {
                      final docs = snapshot.data!.docs;
                      for (var doc in docs) {
                        final data = doc.data() as Map<String, dynamic>;
                        final catName = data['name'] ?? '';
                        if (catName.toString().trim().isNotEmpty) {
                          categories.add(catName.toString().trim());
                        }
                      }
                    } else if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      categories.add('Loading...');
                    }

                    return _buildDropdownFilter(categoryFilter, categories, (
                      val,
                    ) {
                      if (val != null && val != 'Loading...') {
                        setState(() => categoryFilter = val);
                      }
                    });
                  },
                ),
              ],
            ),
          ),

          // Table
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: 1350),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Table Header
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    color: Colors.grey[50],
                    child: Row(
                      children: const [
                        SizedBox(
                          width: 250,
                          child: Text(
                            'SELLER',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 150,
                          child: Text(
                            'BUSINESS NAME',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 130,
                          child: Text(
                            'PHONE',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 120,
                          child: Text(
                            'CATEGORY',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 180,
                          child: Text(
                            'PLAN',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 120,
                          child: Text(
                            'REQUEST DATE',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 120,
                          child: Text(
                            'STATUS',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 200,
                          child: Text(
                            'ACTIONS',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 50,
                          child: Text(
                            '',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Color(0xFFEEEEEE)),
                  // Table Rows
                  ...docs
                      .map(
                        (doc) => ExpandableSellerRow(
                          doc: doc,
                          onApprove:
                              (id, duration) => _handleApprove(id, duration),
                          onReject: (id) => _handleReject(id),
                          onDelete: (id) => _handleDelete(id),
                          onBan: (id) => _handleBan(id),
                          onUnban: (id) => _handleUnban(id),
                        ),
                      )
                      .toList(),
                ],
              ),
            ),
          ),

          // Pagination Footer (Dummy)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Showing 1 to ${docs.length} of ${docs.length} results",
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.chevron_left, color: Colors.grey),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        "1",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.chevron_right, color: Colors.grey),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownFilter(
    String value,
    List<String> items,
    void Function(String?) onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[200]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : items.first,
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
          items:
              items.map((String item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(
                    item,
                    style: TextStyle(color: Colors.grey[700]!, fontSize: 14),
                  ),
                );
              }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // THE CRITICAL ADMIN APPROVAL LOGIC
  // -------------------------------------------------------------
  Future<void> _handleApprove(String sellerId, int planDurationDays) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );
      final sellerRef = FirebaseFirestore.instance
          .collection('sellers')
          .doc(sellerId);
      final adminUserId = "admin_panel";

      final approvalDate = DateTime.now();

      // Check existing subscription to apply renewal policy
      final sellerSnap = await sellerRef.get();
      final sellerData = sellerSnap.data() ?? {};

      DateTime? currentEndDate;
      if (sellerData['subscriptionEndDate'] is Timestamp) {
        currentEndDate = (sellerData['subscriptionEndDate'] as Timestamp).toDate();
      }

      final bool isBeforeExpiry =
          currentEndDate != null && currentEndDate.isAfter(approvalDate);

      DateTime subscriptionStartDate;
      DateTime subscriptionEndDate;

      if (isBeforeExpiry) {
        // Renewal before expiry: Extend from existing expiry date
        subscriptionStartDate = currentEndDate!;
        subscriptionEndDate = DateTime(
          subscriptionStartDate.year,
          subscriptionStartDate.month,
          subscriptionStartDate.day + planDurationDays,
          23,
          59,
          59,
          999,
        );
      } else {
        // First approval or renewal after expiry: Start from renewal activation date
        subscriptionStartDate = DateTime(
          approvalDate.year,
          approvalDate.month,
          approvalDate.day,
          0,
          0,
          0,
        );
        subscriptionEndDate = DateTime(
          subscriptionStartDate.year,
          subscriptionStartDate.month,
          subscriptionStartDate.day + planDurationDays - 1,
          23,
          59,
          59,
          999,
        );
      }

      final int effectiveDuration = planDurationDays;
      final String planName = sellerData['pendingPlanName'] ??
          sellerData['selectedPlanName'] ??
          'Store Plan';
      final String planId = sellerData['pendingPlanId'] ??
          sellerData['selectedPlanId'] ??
          '';

      final batch = FirebaseFirestore.instance.batch();

      // 1. Update seller document
      batch.update(sellerRef, {
        'registrationStatus': 'approved',
        'subscriptionStatus': 'active',
        'renewalStatus': 'none',
        'adminVerified': true,
        'storeAccess': true,
        'subscriptionStartDate': Timestamp.fromDate(subscriptionStartDate),
        'subscriptionEndDate': Timestamp.fromDate(subscriptionEndDate),
        'subscriptionDuration': effectiveDuration,
        'planDurationDays': effectiveDuration,
        'approvedAt': Timestamp.fromDate(approvalDate),
        'lastRenewedAt': Timestamp.fromDate(approvalDate),
        'verifiedAt': Timestamp.fromDate(approvalDate),
        'verifiedBy': adminUserId,
        'pendingPlanId': FieldValue.delete(),
        'pendingPlanName': FieldValue.delete(),
        'pendingPlanDuration': FieldValue.delete(),
        'pendingPlanPrice': FieldValue.delete(),
        'pendingTransactionId': FieldValue.delete(),
        'pendingPaymentMethod': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // 2. Update subscription/details
      final detailsRef = sellerRef.collection('subscription').doc('details');
      batch.set(detailsRef, {
        'sellerId': sellerId,
        'planId': planId,
        'planName': planName,
        'durationDays': effectiveDuration,
        'startDate': Timestamp.fromDate(subscriptionStartDate),
        'expiryDate': Timestamp.fromDate(subscriptionEndDate),
        'lastRenewedAt': Timestamp.fromDate(approvalDate),
        'renewalStatus': 'none',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 3. Record in subscription_history subcollection
      final historyRef = sellerRef.collection('subscription_history').doc();
      batch.set(historyRef, {
        'historyId': historyRef.id,
        'sellerId': sellerId,
        'planId': planId,
        'planName': planName,
        'durationDays': effectiveDuration,
        'startDate': Timestamp.fromDate(subscriptionStartDate),
        'expiryDate': Timestamp.fromDate(subscriptionEndDate),
        'actionType': isBeforeExpiry ? 'renewal_extended' : 'approval_activated',
        'paymentMethod': sellerData['pendingPaymentMethod'] ?? 'Admin Approved',
        'transactionId': sellerData['pendingTransactionId'] ?? 'ADMIN-${approvalDate.millisecondsSinceEpoch}',
        'performedBy': 'admin',
        'adminNotes': 'Approved via Admin Panel',
        'timestamp': FieldValue.serverTimestamp(),
      });

      await batch.commit();
      if (mounted) {
        Navigator.pop(context); // close dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Seller approved successfully! Access granted.",
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Failed to approve seller: $e")));
      }
    }
  }

  // -------------------------------------------------------------
  // REJECTION LOGIC
  // -------------------------------------------------------------
  Future<void> _handleReject(String sellerId) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );
      final sellerRef = FirebaseFirestore.instance
          .collection('sellers')
          .doc(sellerId);

      await sellerRef.update({
        'registrationStatus': 'rejected',
        'subscriptionStatus': 'cancelled',
        'adminVerified': false,
        'storeAccess': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Seller request was rejected.",
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Failed to reject seller: $e")));
      }
    }
  }

  // -------------------------------------------------------------
  // BAN LOGIC
  // -------------------------------------------------------------
  Future<void> _handleBan(String sellerId) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Ban Seller"),
            content: const Text(
              "Are you sure you want to ban this seller? This will immediately revoke their store access.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                child: const Text("Ban", style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
    );

    if (confirm == true) {
      try {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder:
              (context) => const Center(child: CircularProgressIndicator()),
        );
        final sellerRef = FirebaseFirestore.instance
            .collection('sellers')
            .doc(sellerId);

        await sellerRef.update({
          'registrationStatus': 'banned',
          'storeAccess': false,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (mounted) {
          Navigator.pop(context); // close progress dialog
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Seller was banned.",
                style: TextStyle(color: Colors.white),
              ),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          Navigator.pop(context); // close progress dialog
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Failed to ban seller: $e")));
        }
      }
    }
  }

  // -------------------------------------------------------------
  // UNBAN LOGIC
  // -------------------------------------------------------------
  Future<void> _handleUnban(String sellerId) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Unban Seller"),
            content: const Text(
              "Are you sure you want to unban this seller? This will restore their store access.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                child: const Text(
                  "Unban",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
    );

    if (confirm == true) {
      try {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder:
              (context) => const Center(child: CircularProgressIndicator()),
        );
        final sellerRef = FirebaseFirestore.instance
            .collection('sellers')
            .doc(sellerId);

        await sellerRef.update({
          'registrationStatus': 'approved',
          'storeAccess': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (mounted) {
          Navigator.pop(context); // close progress dialog
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Seller was unbanned successfully.",
                style: TextStyle(color: Colors.white),
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          Navigator.pop(context); // close progress dialog
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Failed to unban seller: $e")));
        }
      }
    }
  }

  // -------------------------------------------------------------
  // DELETE LOGIC
  // -------------------------------------------------------------
  Future<void> _handleDelete(String sellerId) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Delete Seller"),
            content: const Text(
              "Are you sure you want to permanently delete this seller? This action cannot be undone.",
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
        showDialog(
          context: context,
          barrierDismissible: false,
          builder:
              (context) => const Center(child: CircularProgressIndicator()),
        );

        final firestore = FirebaseFirestore.instance;

        // Delete the subscription subcollection details first
        await firestore
            .collection('sellers')
            .doc(sellerId)
            .collection('subscription')
            .doc('details')
            .delete();

        // Then delete the main seller document
        await firestore.collection('sellers').doc(sellerId).delete();

        if (mounted) {
          Navigator.pop(context); // close progress dialog
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Seller deleted successfully.",
                style: TextStyle(color: Colors.white),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          Navigator.pop(context); // close progress dialog
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Failed to delete seller: $e")),
          );
        }
      }
    }
  }
}

class ExpandableSellerRow extends StatefulWidget {
  final QueryDocumentSnapshot doc;
  final Function(String, int) onApprove;
  final Function(String) onReject;
  final Function(String) onDelete;
  final Function(String) onBan;
  final Function(String) onUnban;

  const ExpandableSellerRow({
    Key? key,
    required this.doc,
    required this.onApprove,
    required this.onReject,
    required this.onDelete,
    required this.onBan,
    required this.onUnban,
  }) : super(key: key);

  @override
  State<ExpandableSellerRow> createState() => _ExpandableSellerRowState();
}

class _ExpandableSellerRowState extends State<ExpandableSellerRow> {
  bool isExpanded = false;

  String _formatDate(DateTime dt) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final m = months[dt.month - 1];
    final d = dt.day.toString().padLeft(2, '0');
    final y = dt.year;
    int hr = dt.hour;
    final min = dt.minute.toString().padLeft(2, '0');
    final ampm = hr >= 12 ? 'PM' : 'AM';
    if (hr > 12) hr -= 12;
    if (hr == 0) hr = 12;
    return '$m $d, $y\n$hr:$min $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.doc.data() as Map<String, dynamic>;
    final name = data['sellerName'] ?? data['fullName'] ?? 'Unknown Seller';
    final storeName = data['storeName'] ?? '-';
    final phone = data['phone'] ?? data['phoneNumber']?.toString() ?? 'N/A';
    final planName = data['selectedPlanName'] ?? data['currentPlan'] ?? '';
    final planPrice = data['planPrice'] ?? 499;
    final planDuration = data['planDurationDays'] ?? 30;
    final status = data['registrationStatus'] ?? 'pending_verification';
    final initial =
        name.toString().isNotEmpty ? name.toString()[0].toUpperCase() : 'S';
    final category = data['category'] ?? 'Shops';

    // Additional Details
    final aboutBusiness = data['aboutBusiness'] ?? 'N/A';
    final location = data['location'] ?? 'N/A';
    final upiId = data['upiId'] ?? 'N/A';
    final uid = data['uid'] ?? widget.doc.id;
    final docStatus = data['status'] ?? 'N/A';
    final subscriptionStatus = data['subscriptionStatus'] ?? 'N/A';

    String dateStr = 'N/A';
    if (data['createdAt'] != null && data['createdAt'] is Timestamp) {
      dateStr = _formatDate((data['createdAt'] as Timestamp).toDate());
    }

    String subStartStr = 'N/A';
    if (data['subscriptionStartDate'] != null &&
        data['subscriptionStartDate'] is Timestamp) {
      subStartStr = _formatDate(
        (data['subscriptionStartDate'] as Timestamp).toDate(),
      );
    }

    String subEndStr = 'N/A';
    if (data['subscriptionEndDate'] != null &&
        data['subscriptionEndDate'] is Timestamp) {
      subEndStr = _formatDate(
        (data['subscriptionEndDate'] as Timestamp).toDate(),
      );
    }

    return Column(
      children: [
        InkWell(
          onTap: () {
            setState(() {
              isExpanded = !isExpanded;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isExpanded ? Colors.blue.withOpacity(0.02) : Colors.white,
              border: const Border(
                bottom: BorderSide(color: Color(0xFFEEEEEE)),
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 250,
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.greenAccent.withOpacity(0.2),
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1B254B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              "uid: ${uid.toString().length >= 8 ? uid.toString().substring(0, 8) + '...' : uid.toString()}",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: Text(
                    storeName,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                SizedBox(
                  width: 130,
                  child: Text(phone, style: TextStyle(color: Colors.grey[600])),
                ),
                SizedBox(
                  width: 120,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.purple.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.storefront,
                            size: 14,
                            color: Colors.purple,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              category,
                              style: const TextStyle(
                                color: Colors.purple,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        planName,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      Text(
                        "(₹$planPrice for $planDuration days)",
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 120,
                  child: Text(
                    dateStr,
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                ),
                SizedBox(
                  width: 120,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _buildStatusBadge(status),
                  ),
                ),
                SizedBox(
                  width: 200,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (status == 'pending_verification') ...[
                        OutlinedButton.icon(
                          onPressed: () => widget.onReject(widget.doc.id),
                          icon: const Icon(
                            Icons.close,
                            size: 16,
                            color: Colors.red,
                          ),
                          label: const Text(
                            "Reject",
                            style: TextStyle(color: Colors.red, fontSize: 12),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: Colors.red.withOpacity(0.5),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 0,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed:
                              () =>
                                  widget.onApprove(widget.doc.id, planDuration),
                          icon: const Icon(
                            Icons.check,
                            size: 16,
                            color: Colors.white,
                          ),
                          label: const Text(
                            "Approve",
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 0,
                            ),
                          ),
                        ),
                      ] else if (status == 'approved') ...[
                        const Text(
                          "Approved",
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ] else if (status == 'rejected') ...[
                        const Text(
                          "Rejected",
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ] else if (status == 'banned') ...[
                        const Text(
                          "Banned",
                          style: TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                      const Spacer(),
                      if (status == 'approved') ...[
                        IconButton(
                          icon: const Icon(
                            Icons.block,
                            color: Colors.orange,
                            size: 20,
                          ),
                          tooltip: "Ban Seller",
                          onPressed: () => widget.onBan(widget.doc.id),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (status == 'banned') ...[
                        IconButton(
                          icon: const Icon(
                            Icons.restore,
                            color: Colors.green,
                            size: 20,
                          ),
                          tooltip: "Unban Seller",
                          onPressed: () => widget.onUnban(widget.doc.id),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 8),
                      ],
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                          size: 20,
                        ),
                        tooltip: "Delete Seller",
                        onPressed: () => widget.onDelete(widget.doc.id),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
                SizedBox(
                  width: 50,
                  child: Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isExpanded)
          Container(
            width: 1350,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              border: const Border(
                bottom: BorderSide(color: Color(0xFFEEEEEE)),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailItem("Business Description", aboutBusiness),
                      const SizedBox(height: 16),
                      _buildDetailItem("Location", location),
                      const SizedBox(height: 16),
                      _buildDetailItem("UPI ID", upiId),
                    ],
                  ),
                ),
                const SizedBox(width: 32),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailItem("Seller Name", name),
                      const SizedBox(height: 16),
                      _buildDetailItem("Phone Number", phone),
                      const SizedBox(height: 16),
                      _buildDetailItem("UID", uid),
                    ],
                  ),
                ),
                const SizedBox(width: 32),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailItem("Store Status", docStatus),
                      const SizedBox(height: 16),
                      _buildDetailItem("Sub Status", subscriptionStatus),
                      const SizedBox(height: 16),
                      _buildDetailItem(
                        "Created At",
                        dateStr.replaceAll('\n', ' '),
                      ),
                      const SizedBox(height: 16),
                      _buildDetailItem(
                        "Sub Start",
                        subStartStr.replaceAll('\n', ' '),
                      ),
                      const SizedBox(height: 16),
                      _buildDetailItem(
                        "Sub End",
                        subEndStr.replaceAll('\n', ' '),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 32),
                Expanded(
                  child: FutureBuilder<List<dynamic>>(
                    future: Future.wait([
                      FirebaseFirestore.instance
                          .collection('sellers')
                          .doc(widget.doc.id)
                          .collection('subscription')
                          .doc('details')
                          .get(),
                      FirebaseFirestore.instance
                          .collection('payments')
                          .where('userId', isEqualTo: widget.doc.id)
                          .where('type', isEqualTo: 'subscription')
                          .get(),
                    ]),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Align(
                          alignment: Alignment.topLeft,
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      }

                      // Check the seller doc directly just in case the query fails or is empty
                      final sellerData =
                          widget.doc.data() as Map<String, dynamic>;
                      final directPaymentId = sellerData['lastPaymentId'];
                      final directSubStatus = sellerData['subscriptionStatus'];

                      Map<String, dynamic>? subData;
                      String? extractedBookingId;
                      if (snapshot.hasData) {
                        final docSnapshot =
                            snapshot.data![0] as DocumentSnapshot;
                        final querySnapshot =
                            snapshot.data![1] as QuerySnapshot;

                        if (docSnapshot.exists) {
                          subData = docSnapshot.data() as Map<String, dynamic>;
                          extractedBookingId = subData['bookingId'];
                        } else if (querySnapshot.docs.isNotEmpty) {
                          final docs = querySnapshot.docs.toList();
                          docs.sort((a, b) {
                            final aData = a.data() as Map<String, dynamic>;
                            final bData = b.data() as Map<String, dynamic>;
                            final aTime =
                                aData['paymentSubmittedAt'] as Timestamp?;
                            final bTime =
                                bData['paymentSubmittedAt'] as Timestamp?;
                            if (aTime == null && bTime == null) return 0;
                            if (aTime == null) return 1;
                            if (bTime == null) return -1;
                            return bTime.compareTo(aTime); // descending
                          });
                          subData = docs.first.data() as Map<String, dynamic>;
                          extractedBookingId = docs.first.id;
                        }
                      }

                      if (subData == null) {
                        if (directPaymentId != null &&
                            directPaymentId.toString().isNotEmpty) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDetailItem("Payment Mode", "UPI (Direct)"),
                              const SizedBox(height: 16),
                              _buildDetailItem(
                                "Txn ID",
                                directPaymentId.toString(),
                              ),
                              const SizedBox(height: 16),
                              _buildDetailItem(
                                "Status",
                                directSubStatus?.toString() ?? "N/A",
                              ),
                            ],
                          );
                        }

                        return const Text(
                          "No payment details",
                          style: TextStyle(color: Colors.grey, fontSize: 12),
                        );
                      }

                      // Remove re-declaration of subData

                      final paymentDateRaw =
                          subData['paymentDate'] ??
                          subData['paymentSubmittedAt'];
                      final paymentTimeRaw = subData['paymentTime'];
                      String dateStr = 'N/A';

                      if (paymentDateRaw != null) {
                        if (paymentDateRaw is Timestamp) {
                          dateStr = _formatDate(
                            paymentDateRaw.toDate(),
                          ).replaceAll('\n', ' ');
                        } else if (paymentDateRaw is String) {
                          dateStr = paymentDateRaw;
                          if (paymentTimeRaw != null &&
                              paymentTimeRaw is String) {
                            String formattedTime = paymentTimeRaw;
                            try {
                              final parts = paymentTimeRaw.split(':');
                              if (parts.length >= 2) {
                                int hour = int.parse(parts[0]);
                                final minute = parts[1].padLeft(2, '0');
                                final ampm = hour >= 12 ? 'PM' : 'AM';
                                if (hour > 12) hour -= 12;
                                if (hour == 0) hour = 12;
                                formattedTime = '$hour:$minute $ampm';
                              }
                            } catch (e) {
                              // Fallback to original if parsing fails
                            }
                            dateStr += " $formattedTime";
                          }
                        }
                      }

                      final paymentMethod = subData['paymentMethod'] ?? 'UPI';
                      final transactionId =
                          subData['transactionId'] ??
                          subData['paymentId'] ??
                          directPaymentId ??
                          'N/A';
                      final paymentStatus =
                          subData['paymentStatus'] ?? directSubStatus ?? 'N/A';
                      final amount = sellerData['planPrice'] ?? 'N/A';
                      final actualPlan =
                          sellerData['selectedPlanName'] ??
                          sellerData['currentPlan'] ??
                          'Premium Plan';
                      final bookingIdDisplay =
                          extractedBookingId ?? subData['bookingId'] ?? 'N/A';

                      String displayStatus = paymentStatus.toString();
                      if (displayStatus.toLowerCase() == 'completed') {
                        displayStatus = 'Paid';
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDetailItem("Item Name", "Seller Subscription"),
                          const SizedBox(height: 16),
                          _buildDetailItem(
                            "Selected Plan",
                            actualPlan.toString(),
                          ),
                          const SizedBox(height: 16),
                          _buildDetailItem(
                            "Subscription Plan ID",
                            subData['planId'] ??
                                sellerData['selectedPlanId'] ??
                                bookingIdDisplay,
                          ),
                          const SizedBox(height: 16),
                          _buildDetailItem("Payment Mode", paymentMethod),
                          const SizedBox(height: 16),
                          _buildDetailItem("Txn ID", transactionId),
                          const SizedBox(height: 16),
                          _buildDetailItem("Status", displayStatus),
                          const SizedBox(height: 16),
                          _buildDetailItem("Paid On", dateStr),
                          const SizedBox(height: 16),
                          _buildDetailItem("Amount", "₹$amount"),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.grey[500],
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF1B254B),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    String text;
    IconData icon;

    switch (status) {
      case 'approved':
        color = Colors.green;
        text = 'Approved';
        icon = Icons.check_circle_outline;
        break;
      case 'rejected':
        color = Colors.red;
        text = 'Rejected';
        icon = Icons.cancel_outlined;
        break;
      case 'pending_verification':
      default:
        color = Colors.orange;
        text = 'Pending';
        icon = Icons.access_time;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

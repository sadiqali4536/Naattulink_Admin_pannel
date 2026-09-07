import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:swiftclean_admin/MVVM/model/models/admin_model.dart';
import 'package:swiftclean_admin/MVVM/utils/rbac_session.dart';
import 'package:swiftclean_admin/MVVM/utils/theme/app_colors.dart';

class ImageKitProvidersPage extends StatefulWidget {
  const ImageKitProvidersPage({super.key});

  @override
  State<ImageKitProvidersPage> createState() => _ImageKitProvidersPageState();
}

class _ImageKitProvidersPageState extends State<ImageKitProvidersPage> {
  final RbacSession _session = RbacSession();
  bool get _canEdit => _session.hasPermission(Modules.settings, Perms.edit);

  Future<void> _showProviderDialog({
    DocumentSnapshot? doc,
    String? preselectedType,
    List<DocumentSnapshot>? existingDocs,
  }) async {
    if (!_canEdit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Insufficient permissions to edit ImageKit providers'),
        ),
      );
      return;
    }

    final isEdit = doc != null;
    final data = isEdit ? doc.data() as Map<String, dynamic> : {};

    String storageType = isEdit
        ? (data['storageType']?.toString() ?? 'banners')
        : (preselectedType ?? 'banners');

    int nextIndex = 1;
    if (!isEdit && existingDocs != null) {
      final prefix =
          'imagekit_${storageType == 'seller_product' ? 'seller_account_' : storageType}';
      Set<int> used = {};
      for (var d in existingDocs) {
        if (d.id.startsWith(prefix)) {
          final numStr = d.id.substring(prefix.length);
          final num = int.tryParse(numStr);
          if (num != null) used.add(num);
        }
      }
      while (used.contains(nextIndex)) {
        nextIndex++;
      }
    }

    final publicKeyCtrl = TextEditingController(
      text: data['publicKey']?.toString() ?? '',
    );
    // privateKey is NOT stored in Firestore — it lives in Vercel environment variables (see secretName)
    final urlEndpointCtrl = TextEditingController(
      text: data['urlEndpoint']?.toString() ?? '',
    );
    final priorityCtrl = TextEditingController(
      text:
          data['priority']?.toString() ?? (isEdit ? '1' : nextIndex.toString()),
    );

    String defaultSecretPrefix =
        'IMAGEKIT_PRIVATE_KEY_${storageType == 'seller_product' ? 'SELLER' : storageType.toUpperCase()}_';
    String secretName =
        data['secretName']?.toString() ?? '$defaultSecretPrefix$nextIndex';

    String existingName = data['name']?.toString() ?? '';
    String existingNumber = isEdit
        ? existingName.replaceAll(RegExp(r'[^0-9]'), '')
        : nextIndex.toString();
    final nameCtrl = TextEditingController(text: existingNumber);

    String defaultFolder = data['defaultFolder']?.toString() ?? '';
    if (!isEdit && defaultFolder.isEmpty) {
      if (storageType == 'banners')
        defaultFolder = 'advertisements/banners/';
      else if (storageType == 'products')
        defaultFolder = 'products/images/';
      else if (storageType == 'services')
        defaultFolder = 'services/';
      else if (storageType == 'workers')
        defaultFolder = 'workers/';
      else if (storageType == 'seller_product')
        defaultFolder = 'seller-products/';
    }
    final folderCtrl = TextEditingController(text: defaultFolder);

    bool isEnabled = data['enabled'] ?? true;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text(
                isEdit ? 'Edit ImageKit Provider' : 'Add ImageKit Provider',
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 500,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTextField(
                        nameCtrl,
                        'Account Number',
                        'e.g., 1',
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 16),

                      Text(
                        'Storage Type',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextFormField(
                        initialValue: storageType,
                        enabled: false,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          filled: true,
                        ),
                      ),

                      const SizedBox(height: 16),
                      _buildTextField(
                        publicKeyCtrl,
                        'Public Key',
                        'public_...',
                      ),

                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.lock_outline,
                              size: 18,
                              color: Colors.orange.shade700,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Private Key — Managed via Vercel',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.orange.shade800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Add the private key as a Vercel environment variable named:',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: Colors.orange.shade700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.shade100,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      secretName,
                                      style: GoogleFonts.robotoMono(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.orange.shade900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),
                      _buildTextField(
                        urlEndpointCtrl,
                        'URL Endpoint',
                        'https://ik.imagekit.io/...',
                      ),

                      const SizedBox(height: 16),
                      Text(
                        'Secret Name (Auto-generated & Read-only)',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextFormField(
                        initialValue: secretName,
                        enabled: false,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          filled: true,
                        ),
                      ),

                      const SizedBox(height: 16),
                      _buildTextField(
                        folderCtrl,
                        'Default Folder',
                        'e.g., advertisements/banners/',
                      ),

                      const SizedBox(height: 16),
                      _buildTextField(
                        priorityCtrl,
                        'Priority (Lower is higher priority)',
                        '1',
                        keyboardType: TextInputType.number,
                      ),

                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Checkbox(
                            value: isEnabled,
                            onChanged: (val) {
                              setStateDialog(() => isEnabled = val ?? true);
                            },
                          ),
                          const Text('Enabled'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.orange.shade900,
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange.shade100,
                    foregroundColor: Colors.orange.shade900,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  onPressed: () async {
                    final priority =
                        int.tryParse(priorityCtrl.text.trim()) ?? 99;

                    final numberStr = nameCtrl.text.trim();
                    String formattedName = 'Account $numberStr';
                    if (storageType == 'banners')
                      formattedName = 'Account $numberStr (Advertisements)';
                    else if (storageType == 'products')
                      formattedName = 'Account $numberStr (Products)';
                    else if (storageType == 'services')
                      formattedName =
                          'Account $numberStr (Services & Products)';
                    else if (storageType == 'workers')
                      formattedName = 'Account $numberStr (Workers)';
                    else if (storageType == 'seller_product')
                      formattedName = 'Seller Account $numberStr';

                    final Map<String, dynamic> providerData = {
                      'name': formattedName,
                      'storageType': storageType,
                      'publicKey': publicKeyCtrl.text.trim(),
                      'urlEndpoint': urlEndpointCtrl.text.trim(),
                      'secretName': secretName,
                      'defaultFolder': folderCtrl.text.trim(),
                      'priority': priority,
                      'enabled': isEnabled,
                      'updatedAt': FieldValue.serverTimestamp(),
                    };

                    if (!isEdit) {
                      providerData['status'] = 'HEALTHY';
                      providerData['successfulUploads'] = 0;
                      providerData['failedUploads'] = 0;
                      providerData['consecutiveFailures'] = 0;
                      providerData['usedThisMonth'] = 0;
                      providerData['usageMonth'] = '-';
                      providerData['createdAt'] = FieldValue.serverTimestamp();
                      providerData['monthlyLimit'] = 10000;
                    }

                    try {
                      if (isEdit) {
                        await FirebaseFirestore.instance
                            .collection('imagekit_providers')
                            .doc(doc.id)
                            .update(providerData);
                      } else {
                        final prefix =
                            'imagekit_${storageType == "seller_product" ? "seller_account_" : storageType}';
                        String docId = '$prefix$nextIndex';
                        await FirebaseFirestore.instance
                            .collection('imagekit_providers')
                            .doc(docId)
                            .set(providerData);
                      }
                      if (mounted) Navigator.pop(context);
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error saving: $e')),
                        );
                      }
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    String hint, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Future<void> _toggleEnabled(DocumentSnapshot doc) async {
    if (!_canEdit) return;
    final data = doc.data() as Map<String, dynamic>;
    final isEnabled = data['enabled'] ?? false;
    try {
      await FirebaseFirestore.instance
          .collection('imagekit_providers')
          .doc(doc.id)
          .update({'enabled': !isEnabled});
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ')));
    }
  }

  Future<void> _deleteProvider(DocumentSnapshot doc) async {
    if (!_canEdit) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Provider?'),
        content: Text(
          'Are you sure you want to delete ? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseFirestore.instance
          .collection('imagekit_providers')
          .doc(doc.id)
          .delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_session.hasPermission(Modules.settings, Perms.view)) {
      return const Center(child: Text('Access Denied'));
    }

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.image, color: Colors.white),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ImageKit Providers',
                        style: GoogleFonts.inter(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Manage ImageKit accounts and credentials used for different application features.',
                        style: GoogleFonts.inter(
                          color: Colors.grey[600],
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (_canEdit)
                ElevatedButton.icon(
                  onPressed: () => _showProviderDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Provider'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 32),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('imagekit_providers')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Error: '));
                if (snapshot.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());

                final docs = snapshot.data!.docs;

                return SingleChildScrollView(
                  child: Column(
                    children: [
                      ProviderGroupCard(
                        title: 'Banners',
                        subtitle:
                            'Used for advertisements and promotional banners',
                        type: 'banners',
                        color: Colors.orange,
                        icon: Icons.image,
                        docs: docs,
                        onAdd: (type, existing) => _showProviderDialog(
                          preselectedType: type,
                          existingDocs: existing,
                        ),
                        onEdit: (doc, type, existing) => _showProviderDialog(
                          doc: doc,
                          preselectedType: type,
                          existingDocs: existing,
                        ),
                        onToggle: _toggleEnabled,
                        onDelete: _deleteProvider,
                        canEdit: _canEdit,
                      ),
                      const SizedBox(height: 16),
                      ProviderGroupCard(
                        title: 'Products',
                        subtitle: 'Used for product images and listings',
                        type: 'products',
                        color: Colors.deepPurpleAccent,
                        icon: Icons.inventory_2,
                        docs: docs,
                        onAdd: (type, existing) => _showProviderDialog(
                          preselectedType: type,
                          existingDocs: existing,
                        ),
                        onEdit: (doc, type, existing) => _showProviderDialog(
                          doc: doc,
                          preselectedType: type,
                          existingDocs: existing,
                        ),
                        onToggle: _toggleEnabled,
                        onDelete: _deleteProvider,
                        canEdit: _canEdit,
                      ),
                      const SizedBox(height: 16),
                      ProviderGroupCard(
                        title: 'Services',
                        subtitle: 'Used for service images and related content',
                        type: 'services',
                        color: AppColors.primary,
                        icon: Icons.settings,
                        docs: docs,
                        onAdd: (type, existing) => _showProviderDialog(
                          preselectedType: type,
                          existingDocs: existing,
                        ),
                        onEdit: (doc, type, existing) => _showProviderDialog(
                          doc: doc,
                          preselectedType: type,
                          existingDocs: existing,
                        ),
                        onToggle: _toggleEnabled,
                        onDelete: _deleteProvider,
                        canEdit: _canEdit,
                      ),
                      const SizedBox(height: 16),
                      ProviderGroupCard(
                        title: 'Workers',
                        subtitle: 'Used for worker images and profiles',
                        type: 'workers',
                        color: Colors.teal,
                        icon: Icons.people,
                        docs: docs,
                        onAdd: (type, existing) => _showProviderDialog(
                          preselectedType: type,
                          existingDocs: existing,
                        ),
                        onEdit: (doc, type, existing) => _showProviderDialog(
                          doc: doc,
                          preselectedType: type,
                          existingDocs: existing,
                        ),
                        onToggle: _toggleEnabled,
                        onDelete: _deleteProvider,
                        canEdit: _canEdit,
                      ),
                      const SizedBox(height: 16),
                      ProviderGroupCard(
                        title: 'Seller Products',
                        subtitle: 'Used for seller product images',
                        type: 'seller_product',
                        color: Colors.pink,
                        icon: Icons.storefront,
                        docs: docs,
                        onAdd: (type, existing) => _showProviderDialog(
                          preselectedType: type,
                          existingDocs: existing,
                        ),
                        onEdit: (doc, type, existing) => _showProviderDialog(
                          doc: doc,
                          preselectedType: type,
                          existingDocs: existing,
                        ),
                        onToggle: _toggleEnabled,
                        onDelete: _deleteProvider,
                        canEdit: _canEdit,
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ProviderGroupCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final String type;
  final Color color;
  final IconData icon;
  final List<DocumentSnapshot> docs;
  final Function(String type, List<DocumentSnapshot> existing) onAdd;
  final Function(
    DocumentSnapshot doc,
    String type,
    List<DocumentSnapshot> existing,
  )
  onEdit;
  final Function(DocumentSnapshot) onToggle;
  final Function(DocumentSnapshot) onDelete;
  final bool canEdit;

  const ProviderGroupCard({
    Key? key,
    required this.title,
    required this.subtitle,
    required this.type,
    required this.color,
    required this.icon,
    required this.docs,
    required this.onAdd,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
    required this.canEdit,
  }) : super(key: key);

  @override
  State<ProviderGroupCard> createState() => _ProviderGroupCardState();
}

class _ProviderGroupCardState extends State<ProviderGroupCard> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    final typeDocs = widget.docs.where((d) {
      final data = d.data() as Map<String, dynamic>;
      return data['storageType'] == widget.type;
    }).toList();

    typeDocs.sort((a, b) {
      final pA = (a.data() as Map<String, dynamic>)['priority'] ?? 999;
      final pB = (b.data() as Map<String, dynamic>)['priority'] ?? 999;
      return pA.compareTo(pB);
    });

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          // Header
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: _isExpanded
                ? const BorderRadius.vertical(top: Radius.circular(12))
                : BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: 0.05),
                borderRadius: _isExpanded
                    ? const BorderRadius.vertical(top: Radius.circular(12))
                    : BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: widget.color,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(widget.icon, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          widget.title,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          widget.subtitle,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: widget.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      ' providers',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: widget.color.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  if (widget.canEdit)
                    ElevatedButton.icon(
                      onPressed: () => widget.onAdd(widget.type, typeDocs),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text(
                        'Add Provider',
                        style: TextStyle(fontSize: 13),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 0,
                        ),
                        minimumSize: const Size(0, 36),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Colors.grey[600],
                  ),
                ],
              ),
            ),
          ),

          // Body
          if (_isExpanded) ...[
            const Divider(height: 1),
            if (typeDocs.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32.0),
                child: Center(
                  child: Text(
                    'No providers configured for .',
                    style: GoogleFonts.inter(color: Colors.grey[500]),
                  ),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 48,
                    dataRowMinHeight: 60,
                    dataRowMaxHeight: 60,
                    horizontalMargin: 24,
                    columnSpacing: 32,
                    headingTextStyle: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                    columns: const [
                      DataColumn(label: Text('#')),
                      DataColumn(label: Text('Account Name')),
                      DataColumn(label: Text('Document ID')),
                      DataColumn(label: Text('Storage Type')),
                      DataColumn(label: Text('Priority')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Usage (Success/Fail)')),
                      DataColumn(label: Text('Monthly Usage')),
                      DataColumn(label: Text('Monthly Limit')),
                      DataColumn(label: Text('Enabled')),
                      DataColumn(label: Text('Actions')),
                    ],
                    rows: List.generate(typeDocs.length, (index) {
                      final doc = typeDocs[index];
                      final data = doc.data() as Map<String, dynamic>;
                      final isEnabled = data['enabled'] ?? false;
                      final status =
                          data['status']?.toString().toUpperCase() ?? 'UNKNOWN';

                      Color statusColor = Colors.grey;
                      Color statusBg = Colors.grey.withValues(alpha: 0.2);
                      if (status == 'HEALTHY') {
                        statusColor = AppColors.success;
                        statusBg = AppColors.success.withValues(alpha: 0.1);
                      } else if (status == 'WARNING') {
                        statusColor = AppColors.warning;
                        statusBg = AppColors.warning.withValues(alpha: 0.1);
                      } else if (status == 'FAILED' || status == 'UNHEALTHY') {
                        statusColor = AppColors.error;
                        statusBg = AppColors.error.withValues(alpha: 0.1);
                      }

                      final formatter = NumberFormat('#,###');
                      final limit = data['monthlyLimit'] ?? 10000;
                      final limitStr = formatter.format(limit);

                      return DataRow(
                        cells: [
                          DataCell(
                            Text(
                              '',
                              style: GoogleFonts.inter(color: Colors.grey[700]),
                            ),
                          ),
                          DataCell(
                            Row(
                              children: [
                                Icon(
                                  Icons.inventory_2_outlined,
                                  size: 18,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  data['name']?.toString() ?? 'Unnamed',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DataCell(
                            Text(
                              doc.id,
                              style: GoogleFonts.inter(color: Colors.grey[600]),
                            ),
                          ),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: widget.color.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.add,
                                    size: 12,
                                    color: widget.color,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    data['storageType']?.toString() ?? '',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: widget.color,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              data['priority']?.toString() ?? '-',
                              style: GoogleFonts.inter(color: Colors.black87),
                            ),
                          ),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: statusBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 8,
                                    color: statusColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    status,
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: statusColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              ' / ',
                              style: GoogleFonts.inter(color: Colors.grey[700]),
                            ),
                          ),
                          DataCell(
                            Text(
                              '',
                              style: GoogleFonts.inter(color: Colors.grey[700]),
                            ),
                          ),
                          DataCell(
                            Text(
                              limitStr,
                              style: GoogleFonts.inter(color: Colors.grey[700]),
                            ),
                          ),
                          DataCell(
                            Transform.scale(
                              scale: 0.8,
                              child: Switch(
                                value: isEnabled,
                                onChanged: widget.canEdit
                                    ? (val) => widget.onToggle(doc)
                                    : null,
                                activeColor: Colors.white,
                                activeTrackColor: Colors.green,
                              ),
                            ),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    size: 18,
                                    color: Colors.blue,
                                  ),
                                  tooltip: 'Edit',
                                  onPressed: widget.canEdit
                                      ? () => widget.onEdit(
                                          doc,
                                          widget.type,
                                          typeDocs,
                                        )
                                      : null,
                                ),
                                PopupMenuButton<String>(
                                  color: Colors.white,
                                  surfaceTintColor: Colors.white,
                                  icon: const Icon(
                                    Icons.more_vert,
                                    size: 18,
                                    color: Colors.grey,
                                  ),
                                  onSelected: (val) {
                                    if (val == 'delete' && widget.canEdit) {
                                      widget.onDelete(doc);
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.delete,
                                            color: Colors.red,
                                            size: 18,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Delete',
                                            style: TextStyle(color: Colors.red),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

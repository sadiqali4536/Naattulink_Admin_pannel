import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:swiftclean_admin/MVVM/model/models/zone_model.dart';
import 'package:swiftclean_admin/MVVM/model/services/zone_service.dart';
import 'package:swiftclean_admin/MVVM/view/pages.dart/Zones/create_edit_zone_page.dart';
import 'package:swiftclean_admin/MVVM/view/pages.dart/Zones/view_zone_page.dart';

class ZonesPage extends StatefulWidget {
  const ZonesPage({super.key});

  @override
  State<ZonesPage> createState() => _ZonesPageState();
}

class _ZonesPageState extends State<ZonesPage> {
  final ZoneService _zoneService = ZoneService();
  String _searchQuery = '';
  String _selectedDistrict = 'All';
  String _selectedStatus = 'All';
  int _currentPage = 0;
  final int _rowsPerPage = 10;
  late Stream<List<ZoneModel>> _zonesStream;

  @override
  void initState() {
    super.initState();
    _zonesStream = _zoneService.streamAllZones();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF4F7FE),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Zones',
                    style: GoogleFonts.inter(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Manage service areas and delivery boundaries.',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.download, size: 18),
                    label: const Text('Export'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black87,
                      side: BorderSide(color: Colors.grey.shade300),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CreateEditZonePage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add, size: 18, color: Colors.black87),
                    label: const Text(
                      'Create Zone', 
                      style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFC107),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          Expanded(
            child: StreamBuilder<List<ZoneModel>>(
              stream: _zonesStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                final allZones = snapshot.data ?? [];

                // Filtering
                var filteredZones =
                    allZones.where((z) {
                      final matchesSearch =
                          _searchQuery.isEmpty ||
                          z.name.toLowerCase().contains(
                            _searchQuery.toLowerCase(),
                          ) ||
                          (z.code?.toLowerCase().contains(
                                _searchQuery.toLowerCase(),
                              ) ??
                              false) ||
                          (z.districtName?.toLowerCase().contains(
                                _searchQuery.toLowerCase(),
                              ) ??
                              false);

                      final matchesDistrict =
                          _selectedDistrict == 'All' ||
                          z.districtName == _selectedDistrict;

                      final matchesStatus =
                          _selectedStatus == 'All' ||
                          (_selectedStatus == 'Active' && z.active) ||
                          (_selectedStatus == 'Inactive' && !z.active);

                      return matchesSearch && matchesDistrict && matchesStatus;
                    }).toList();

                // Sort by Priority ascending
                filteredZones.sort((a, b) => a.priority.compareTo(b.priority));

                // Stats
                int totalZones = allZones.length;
                int activeZones = allZones.where((z) => z.active).length;
                int inactiveZones = totalZones - activeZones;
                int totalDistricts =
                    allZones
                        .map((z) => z.districtName)
                        .toSet()
                        .where((d) => d != null)
                        .length;

                int totalItems = filteredZones.length;
                int totalPages = (totalItems / _rowsPerPage).ceil();

                if (_currentPage >= totalPages && totalPages > 0) {
                  _currentPage = totalPages - 1;
                } else if (totalPages == 0) {
                  _currentPage = 0;
                }

                List<ZoneModel> paginatedZones =
                    filteredZones
                        .skip(_currentPage * _rowsPerPage)
                        .take(_rowsPerPage)
                        .toList();

                return Column(
                  children: [
                    _buildStats(
                      totalZones,
                      activeZones,
                      inactiveZones,
                    ),
                    const SizedBox(height: 24),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
                          ],
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: _buildFilters(allZones),
                            ),
                            const Divider(height: 1),
                            Expanded(
                              child: _buildDataTable(
                                paginatedZones,
                                _currentPage * _rowsPerPage,
                              ),
                            ),
                            const Divider(height: 1),
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: _buildPagination(
                                totalPages, 
                                totalItems, 
                                _currentPage * _rowsPerPage, 
                                paginatedZones.length,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(int total, int active, int inactive) {
    return Row(
      children: [
        _statCard('Total Zones', total.toString(), Colors.blue, Icons.map),
        const SizedBox(width: 16),
        _statCard('Active Zones', active.toString(), Colors.green, Icons.check_circle_outline),
        const SizedBox(width: 16),
        _statCard('Inactive Zones', inactive.toString(), Colors.orange, Icons.schedule),
      ],
    );
  }

  Widget _statCard(String title, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade100),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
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
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(List<ZoneModel> allZones) {
    final districts = [
      'All',
      ...allZones.map((z) => z.districtName ?? 'Unknown').toSet(),
    ];

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search zones...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onChanged:
                (val) => setState(() {
                  _searchQuery = val;
                  _currentPage = 0;
                }),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 1,
          child: DropdownButtonFormField<String>(
            value: _selectedDistrict,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            items:
                districts
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
            onChanged:
                (val) => setState(() {
                  _selectedDistrict = val!;
                  _currentPage = 0;
                }),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 1,
          child: DropdownButtonFormField<String>(
            value: _selectedStatus,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            items: const [
              DropdownMenuItem(value: 'All', child: Text('All Status')),
              DropdownMenuItem(value: 'Active', child: Text('Active')),
              DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
            ],
            onChanged:
                (val) => setState(() {
                  _selectedStatus = val!;
                  _currentPage = 0;
                }),
          ),
        ),
      ],
    );
  }

  Widget _buildDataTable(List<ZoneModel> zones, int startIndex) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          headingRowColor: MaterialStateProperty.all(Colors.transparent),
          dataRowMaxHeight: 65,
          dataRowMinHeight: 65,
          horizontalMargin: 24,
          headingTextStyle: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: const Color(0xFF64748B),
            fontSize: 13,
          ),
          columns: const [
            DataColumn(label: Text('ZONE DETAILS')),
            DataColumn(label: Text('CODE')),
            DataColumn(label: Text('DISTRICT')),
            DataColumn(label: Text('PRIORITY')),
            DataColumn(label: Text('BOUNDARY POINTS')),
            DataColumn(label: Text('STATUS')),
            DataColumn(label: Text('CREATED ON')),
            DataColumn(label: Text('ACTIONS')),
          ],
          rows:
              zones.asMap().entries.map((entry) {
                final index = entry.key;
                final zone = entry.value;
                final createdStr =
                    zone.createdAt != null
                        ? DateFormat('dd MMM yyyy').format(zone.createdAt!)
                        : 'N/A';

                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        zone.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    DataCell(Text(zone.code ?? 'N/A')),
                    DataCell(Text(zone.districtName ?? 'N/A')),
                    DataCell(Text(zone.priority.toString())),
                    DataCell(Text('${zone.polygon.length} points')),
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color:
                              zone.active
                                  ? Colors.green.withOpacity(0.1)
                                  : Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          zone.active ? 'Active' : 'Inactive',
                          style: TextStyle(
                            color: zone.active ? Colors.green : Colors.orange,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    DataCell(Text(createdStr)),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.visibility_outlined,
                              color: Colors.blue,
                            ),
                            tooltip: 'View',
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (context) => ViewZonePage(zone: zone),
                                ),
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: Colors.orange,
                            ),
                            tooltip: 'Edit',
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (context) =>
                                          CreateEditZonePage(zoneId: zone.id),
                                ),
                              );
                            },
                          ),
                          PopupMenuButton<String>(
                            onSelected: (action) => _handleAction(action, zone),
                            itemBuilder:
                                (context) => [
                                  PopupMenuItem(
                                    value: zone.active ? 'disable' : 'activate',
                                    child: Text(
                                      zone.active ? 'Disable' : 'Activate',
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'duplicate',
                                    child: Text('Duplicate'),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text(
                                      'Delete',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ),
                                ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
        ),
      ),
    );
  }

  void _handleAction(String action, ZoneModel zone) {
    if (action == 'disable') {
      _zoneService.deactivateZone(zone.id);
    } else if (action == 'activate') {
      _zoneService.updateZone(
        zone.id,
        ZoneModel(
          id: zone.id,
          name: zone.name,
          polygon: zone.polygon,
          priority: zone.priority,
          active: true,
          code: zone.code,
          districtId: zone.districtId,
          districtName: zone.districtName,
          stateId: zone.stateId,
          stateName: zone.stateName,
          createdAt: zone.createdAt,
        ),
      );
    } else if (action == 'delete') {
      _showDeleteConfirmation(zone);
    } else if (action == 'duplicate') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CreateEditZonePage(duplicateFromZone: zone),
        ),
      );
    }
  }

  void _showDeleteConfirmation(ZoneModel zone) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Delete Zone?'),
            content: Text('Are you sure you want to delete ${zone.name}?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () {
                  _zoneService.deleteZone(zone.id);
                  Navigator.pop(context);
                },
                child: const Text(
                  'Delete',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
    );
  }

  Widget _buildPagination(int totalPages, int totalItems, int startIndex, int currentCount) {
    if (totalItems == 0) return const SizedBox.shrink();
    
    int end = startIndex + currentCount;
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Showing ${startIndex + 1} to $end of $totalItems entries',
          style: GoogleFonts.inter(color: Colors.grey.shade500, fontSize: 13),
        ),
        Row(
          children: [
            _pageButton(Icons.chevron_left, _currentPage > 0 ? () => setState(() => _currentPage--) : null),
            const SizedBox(width: 8),
            for (int i = 0; i < totalPages; i++)
              if (i == 0 || i == totalPages - 1 || (i >= _currentPage - 1 && i <= _currentPage + 1))
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: InkWell(
                    onTap: i == _currentPage ? null : () => setState(() => _currentPage = i),
                    child: Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == _currentPage ? const Color(0xFFFFC107) : Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text('${i + 1}', style: TextStyle(
                        color: i == _currentPage ? Colors.white : Colors.grey.shade700,
                        fontWeight: i == _currentPage ? FontWeight.bold : FontWeight.normal,
                      )),
                    ),
                  ),
                )
              else if (i == 1 && _currentPage > 2 || i == totalPages - 2 && _currentPage < totalPages - 3)
                const Padding(padding: EdgeInsets.symmetric(horizontal: 4.0), child: Text('...')),
            const SizedBox(width: 8),
            _pageButton(Icons.chevron_right, _currentPage < totalPages - 1 ? () => setState(() => _currentPage++) : null),
          ],
        ),
      ],
    );
  }

  Widget _pageButton(IconData icon, VoidCallback? onPressed) {
    return InkWell(
      onTap: onPressed,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(4),
          color: Colors.white,
        ),
        child: Icon(icon, size: 16, color: onPressed == null ? Colors.grey.shade300 : Colors.grey.shade700),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:swiftclean_admin/MVVM/model/models/zone_model.dart';
import 'package:swiftclean_admin/MVVM/model/services/zone_service.dart';
import 'package:swiftclean_admin/MVVM/utils/zone_polygon_utils.dart';
import 'package:google_fonts/google_fonts.dart';
import 'widgets/zone_map_editor.dart';
import 'widgets/zone_map_editor_state.dart';

class CreateEditZonePage extends StatefulWidget {
  final String? zoneId;
  final ZoneModel? duplicateFromZone;

  const CreateEditZonePage({super.key, this.zoneId, this.duplicateFromZone});

  @override
  State<CreateEditZonePage> createState() => _CreateEditZonePageState();
}

class _CreateEditZonePageState extends State<CreateEditZonePage> {
  final _formKey = GlobalKey<FormState>();
  final _zoneService = ZoneService();

  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _priorityController = TextEditingController(text: '1');

  String? _selectedDistrict;
  bool _isActive = true;

  List<LatLng> _polygonPoints = [];
  List<ZoneModel> _existingZones = [];
  String? _testResult;

  final GlobalKey<ZoneMapEditorState> _mapEditorKey =
      GlobalKey<ZoneMapEditorState>();
  ZoneMapMode _currentMode = ZoneMapMode.idle;
  bool _canUndo = false;
  bool _canRedo = false;
  bool _hasPoints = false;
  bool _isLoading = true;

  final List<String> _districts = [
    'Kozhikode',
    'Kannur',
    'Wayanad',
    'Malappuram',
    'Ernakulam',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() async {
    final activeZones = await _zoneService.getActiveZones();
    if (mounted) {
      setState(() {
        _existingZones =
            activeZones.where((z) => z.id != widget.zoneId).toList();
      });
    }

    if (widget.duplicateFromZone != null) {
      _populateFromZone(widget.duplicateFromZone!, isDuplicate: true);
      await _generateNextZoneCode();
    } else if (widget.zoneId != null) {
      final zone = await _zoneService.getZoneById(widget.zoneId!);
      if (zone != null) {
        _populateFromZone(zone, isDuplicate: false);
      }
    } else {
      await _generateNextZoneCode();
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _generateNextZoneCode() async {
    try {
      final allZones = await _zoneService.getAllZones();
      int maxCode = 0;
      for (var zone in allZones) {
        if (zone.code != null && zone.code!.startsWith('Z-')) {
          final codeStr = zone.code!.substring(2);
          final codeInt = int.tryParse(codeStr);
          if (codeInt != null && codeInt > maxCode) {
            maxCode = codeInt;
          }
        }
      }
      final nextCode = (maxCode + 1).toString().padLeft(2, '0');
      if (mounted) {
        setState(() {
          _codeController.text = nextCode;
        });
      }
    } catch (e) {
      debugPrint("Error generating zone code: $e");
    }
  }

  void _populateFromZone(ZoneModel zone, {required bool isDuplicate}) {
    setState(() {
      _nameController.text = isDuplicate ? '${zone.name} (Copy)' : zone.name;

      String code = zone.code ?? '';
      if (code.startsWith('Z-')) {
        code = code.substring(2);
      }
      _codeController.text = isDuplicate ? '' : code;

      _priorityController.text = zone.priority.toString();
      _isActive = zone.active;

      if (_districts.contains(zone.districtName)) {
        _selectedDistrict = zone.districtName;
      } else if (zone.districtName != null) {
        _districts.add(zone.districtName!);
        _selectedDistrict = zone.districtName;
      }

      _polygonPoints =
          zone.polygon.map((p) => LatLng(p['lat']!, p['lng']!)).toList();
      _hasPoints = _polygonPoints.isNotEmpty;
    });
  }

  void _handleTestLocation(LatLng position) async {
    final activeZones = await _zoneService.getActiveZones();
    List<ZoneModel> matches = [];

    for (var zone in activeZones) {
      List<LatLngPoint> zonePoints =
          zone.polygon.map((p) => LatLngPoint(p['lat']!, p['lng']!)).toList();
      if (ZonePolygonUtils.isPointInsidePolygon(
        position.latitude,
        position.longitude,
        zonePoints,
      )) {
        matches.add(zone);
      }
    }

    if (matches.isEmpty) {
      setState(() {
        _testResult = 'Matched Zone: None\nService Available: NO';
      });
    } else {
      matches.sort((a, b) => a.priority.compareTo(b.priority));
      setState(() {
        _testResult =
            'Matched Zone: ${matches.first.name}\nPriority: ${matches.first.priority}\nService Available: YES';
      });
    }
  }

  void _saveZone() async {
    if (!_formKey.currentState!.validate()) return;
    if (_polygonPoints.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please draw a valid service area with at least 3 points.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    List<LatLngPoint> testPoints =
        _polygonPoints
            .map((p) => LatLngPoint(p.latitude, p.longitude))
            .toList();
    if (ZonePolygonUtils.hasSelfIntersection(testPoints)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Invalid Boundary: The polygon boundary crosses itself. Please adjust the points before saving.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    List<Map<String, double>> polyMap =
        _polygonPoints
            .map((p) => {'lat': p.latitude, 'lng': p.longitude})
            .toList();

    // Check overlap
    final overlapCheck = await _zoneService.checkOverlap(
      polyMap,
      excludeZoneId: widget.zoneId,
    );
    if (overlapCheck.hasOverlap) {
      bool proceed = await _showOverlapWarning(overlapCheck.overlappingZones);
      if (!proceed) return;
    }

    String finalCode = _codeController.text.trim();
    if (finalCode.isNotEmpty && !finalCode.startsWith('Z-')) {
      finalCode = 'Z-$finalCode';
    }

    final newZone = ZoneModel(
      id: widget.zoneId ?? '',
      name: _nameController.text.trim(),
      polygon: polyMap,
      priority: int.tryParse(_priorityController.text) ?? 1,
      active: _isActive,
      code: finalCode,
      districtName: _selectedDistrict,
      districtId: _selectedDistrict?.toLowerCase(),
    );

    try {
      if (widget.zoneId != null && widget.duplicateFromZone == null) {
        await _zoneService.updateZone(widget.zoneId!, newZone);
      } else {
        await _zoneService.addZone(newZone);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving zone: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<bool> _showOverlapWarning(List<ZoneModel> overlaps) async {
    return await showDialog<bool>(
          context: context,
          builder:
              (context) => AlertDialog(
                title: const Text(
                  '⚠ Zone Boundary Overlap',
                  style: TextStyle(color: Colors.orange),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('This zone overlaps with:'),
                    const SizedBox(height: 8),
                    ...overlaps.map(
                      (z) => Text('• ${z.name} (Priority: ${z.priority})'),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'The zone with the higher priority (lower number) will be selected when a location belongs to multiple zones.',
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Continue Anyway'),
                  ),
                ],
              ),
        ) ??
        false;
  }

  InputDecoration _buildInputDecoration(
    String label, {
    String? prefixText,
    String? helperText,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey.shade700, fontSize: 14),
      prefixText: prefixText,
      helperText: helperText,
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF0F2E5A), width: 1.5),
      ),
    );
  }

  Widget _buildModeButton(String text, ZoneMapMode mode, IconData icon) {
    final bool isSelected = _currentMode == mode;
    return ElevatedButton.icon(
      onPressed: () {
        _mapEditorKey.currentState?.setMode(
          isSelected ? ZoneMapMode.idle : mode,
        );
      },
      icon: Icon(
        icon,
        size: 16,
        color: isSelected ? Colors.white : const Color(0xFF0F2E5A),
      ),
      label: Text(
        text,
        style: TextStyle(
          color: isSelected ? Colors.white : const Color(0xFF0F2E5A),
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor:
            isSelected ? const Color(0xFF0F2E5A) : Colors.blue.shade50,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.zoneId != null && widget.duplicateFromZone == null
              ? 'Edit Zone'
              : 'Create Zone',
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Row(
                children: [
                  // Form sidebar
                  Container(
                    width: 350,
                    color: Colors.white,
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _formKey,
                      child: ListView(
                        children: [
                          Text(
                            widget.zoneId != null &&
                                    widget.duplicateFromZone == null
                                ? 'Edit Zone Details'
                                : 'New Zone Details',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F2E5A),
                            ),
                          ),
                          const SizedBox(height: 24),
                          TextFormField(
                            controller: _nameController,
                            decoration: _buildInputDecoration('Zone Name *'),
                            validator: (v) => v!.isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _codeController,
                            decoration: _buildInputDecoration(
                              'Zone Code',
                              prefixText: 'Z-',
                            ),
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            value: _selectedDistrict,
                            decoration: _buildInputDecoration('District *'),
                            items:
                                _districts
                                    .map(
                                      (d) => DropdownMenuItem(
                                        value: d,
                                        child: Text(d),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                (v) => setState(() => _selectedDistrict = v),
                            validator: (v) => v == null ? 'Required' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _priorityController,
                            decoration: _buildInputDecoration(
                              'Priority *',
                              helperText: 'Lower number = higher priority',
                            ),
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              if (v!.isEmpty) return 'Required';
                              if (int.tryParse(v) == null || int.parse(v) < 1)
                                return 'Must be a positive integer';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          SwitchListTile(
                            title: const Text('Status (Active)'),
                            value: _isActive,
                            onChanged: (v) => setState(() => _isActive = v),
                            activeColor: const Color(0xFF0F2E5A),
                            contentPadding: EdgeInsets.zero,
                          ),
                          const SizedBox(height: 16),
                          const Divider(height: 32),
                          Text(
                            'Custom Boundary',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Use the tools on the map to draw and edit the service area for this zone.',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _buildModeButton(
                                'Draw',
                                ZoneMapMode.drawing,
                                Icons.draw,
                              ),
                              _buildModeButton(
                                'Edit',
                                ZoneMapMode.editing,
                                Icons.edit,
                              ),
                              _buildModeButton(
                                'Add Point',
                                ZoneMapMode.addingPoint,
                                Icons.add_location,
                              ),
                              _buildModeButton(
                                'Delete',
                                ZoneMapMode.deletingPoint,
                                Icons.delete,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.undo),
                                onPressed:
                                    _canUndo
                                        ? () =>
                                            _mapEditorKey.currentState?.undo()
                                        : null,
                                tooltip: 'Undo',
                              ),
                              IconButton(
                                icon: const Icon(Icons.redo),
                                onPressed:
                                    _canRedo
                                        ? () =>
                                            _mapEditorKey.currentState?.redo()
                                        : null,
                                tooltip: 'Redo',
                              ),
                              ElevatedButton.icon(
                                onPressed:
                                    _hasPoints
                                        ? () =>
                                            _mapEditorKey.currentState
                                                ?.clearPolygon()
                                        : null,
                                icon: const Icon(Icons.clear_all, size: 16),
                                label: const Text('Clear'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red.shade50,
                                  foregroundColor: Colors.red,
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed:
                                    _hasPoints
                                        ? () =>
                                            _mapEditorKey.currentState
                                                ?.fitToPolygon()
                                        : null,
                                icon: const Icon(Icons.zoom_out_map, size: 16),
                                label: const Text('Fit'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue.shade50,
                                  foregroundColor: const Color(0xFF0F2E5A),
                                ),
                              ),
                            ],
                          ),

                          if (_currentMode == ZoneMapMode.drawing &&
                              _hasPoints) ...[
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () {
                                _mapEditorKey.currentState?.setMode(
                                  ZoneMapMode.editing,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                              ),
                              child: const Text(
                                'Finish Drawing',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: _saveZone,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F2E5A),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 2,
                            ),
                            child: const Text(
                              'Save Zone',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Map
                  Expanded(
                    child: ZoneMapEditor(
                      key: _mapEditorKey,
                      initialPolygon: _polygonPoints,
                      existingZones: _existingZones,
                      onPolygonChanged: (points) {
                        _polygonPoints = points;
                      },
                      onStateChanged: (mode, undoable, redoable, hasPts) {
                        setState(() {
                          _currentMode = mode;
                          _canUndo = undoable;
                          _canRedo = redoable;
                          _hasPoints = hasPts;
                        });
                      },
                      onTestLocation: _handleTestLocation,
                      testResult: _testResult,
                    ),
                  ),
                ],
              ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:swiftclean_admin/MVVM/model/models/zone_model.dart';
import 'package:swiftclean_admin/MVVM/utils/zone_polygon_utils.dart';
import 'package:google_fonts/google_fonts.dart';

class ViewZonePage extends StatefulWidget {
  final ZoneModel zone;

  const ViewZonePage({super.key, required this.zone});

  @override
  State<ViewZonePage> createState() => _ViewZonePageState();
}

class _ViewZonePageState extends State<ViewZonePage> {
  GoogleMapController? _mapController;
  Set<Polygon> _polygons = {};
  String? _testResult;

  @override
  void initState() {
    super.initState();
    _setupPolygon();
  }

  void _setupPolygon() {
    if (widget.zone.polygon.isEmpty) return;

    List<LatLng> points = widget.zone.polygon
        .map((p) => LatLng(p['lat']!, p['lng']!))
        .toList();

    _polygons.add(
      Polygon(
        polygonId: PolygonId(widget.zone.id),
        points: points,
        fillColor: Colors.blue.withOpacity(0.3),
        strokeColor: Colors.blue,
        strokeWidth: 2,
      ),
    );
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    if (widget.zone.polygon.isNotEmpty) {
      _fitMapToPolygon();
    }
  }

  void _fitMapToPolygon() {
    if (widget.zone.polygon.isEmpty) return;

    double minLat = widget.zone.polygon.first['lat']!;
    double maxLat = widget.zone.polygon.first['lat']!;
    double minLng = widget.zone.polygon.first['lng']!;
    double maxLng = widget.zone.polygon.first['lng']!;

    for (var p in widget.zone.polygon) {
      if (p['lat']! < minLat) minLat = p['lat']!;
      if (p['lat']! > maxLat) maxLat = p['lat']!;
      if (p['lng']! < minLng) minLng = p['lng']!;
      if (p['lng']! > maxLng) maxLng = p['lng']!;
    }

    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        50.0, // padding
      ),
    );
  }

  void _handleMapTap(LatLng position) {
    // Test Location
    List<LatLngPoint> zonePoints = widget.zone.polygon
        .map((p) => LatLngPoint(p['lat']!, p['lng']!))
        .toList();
    
    bool isInside = ZonePolygonUtils.isPointInsidePolygon(
      position.latitude, position.longitude, zonePoints
    );

    setState(() {
      _testResult = isInside 
          ? 'Matched Zone: ${widget.zone.name} (Priority: ${widget.zone.priority})\nService Available: YES'
          : 'Matched Zone: None\nService Available: NO';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_testResult!),
        backgroundColor: isInside ? Colors.green : Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initialPos = widget.zone.polygon.isNotEmpty
        ? LatLng(widget.zone.polygon.first['lat']!, widget.zone.polygon.first['lng']!)
        : const LatLng(11.2588, 75.7804); // Default to Kozhikode

    return Scaffold(
      appBar: AppBar(
        title: Text('View Zone: ${widget.zone.name}'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: Row(
        children: [
          // Sidebar details
          Container(
            width: 300,
            padding: const EdgeInsets.all(24),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow('Zone Name', widget.zone.name),
                _buildDetailRow('Zone Code', widget.zone.code ?? 'N/A'),
                _buildDetailRow('District', widget.zone.districtName ?? 'N/A'),
                _buildDetailRow('Priority', widget.zone.priority.toString()),
                _buildDetailRow('Status', widget.zone.active ? 'Active' : 'Inactive'),
                const Divider(height: 48),
                Text('Test Location', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                const Text('Click anywhere on the map to test if the location falls inside this zone.'),
                const SizedBox(height: 16),
                if (_testResult != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    color: Colors.grey.shade100,
                    child: Text(_testResult!),
                  ),
              ],
            ),
          ),
          // Map
          Expanded(
            child: GoogleMap(
              initialCameraPosition: CameraPosition(target: initialPos, zoom: 12),
              polygons: _polygons,
              onMapCreated: _onMapCreated,
              onTap: _handleMapTap,
              mapType: MapType.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ],
      ),
    );
  }
}

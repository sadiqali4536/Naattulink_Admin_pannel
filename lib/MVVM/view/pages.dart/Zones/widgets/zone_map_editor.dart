import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:swiftclean_admin/MVVM/utils/zone_polygon_utils.dart';
import 'package:swiftclean_admin/MVVM/model/models/zone_model.dart';
import 'zone_map_editor_state.dart';

class ZoneMapEditor extends StatefulWidget {
  final List<LatLng> initialPolygon;
  final Function(List<LatLng>) onPolygonChanged;
  final Function(LatLng)? onTestLocation;
  final String? testResult;
  final List<ZoneModel>? existingZones;
  final void Function(
    ZoneMapMode mode,
    bool canUndo,
    bool canRedo,
    bool hasPoints,
  )?
  onStateChanged;

  const ZoneMapEditor({
    super.key,
    required this.initialPolygon,
    required this.onPolygonChanged,
    this.onTestLocation,
    this.testResult,
    this.existingZones,
    this.onStateChanged,
  });

  @override
  State<ZoneMapEditor> createState() => ZoneMapEditorState();
}

class ZoneMapEditorState extends State<ZoneMapEditor> {
  final Completer<GoogleMapController> _controller = Completer();
  ZoneMapMode _currentMode = ZoneMapMode.idle;

  List<LatLng> _polygonPoints = [];
  final UndoRedoManager _undoRedoManager = UndoRedoManager();

  static const CameraPosition _kDefaultPosition = CameraPosition(
    target: LatLng(11.2588, 75.7804),
    zoom: 12,
  );

  @override
  void initState() {
    super.initState();
    _polygonPoints = List.from(widget.initialPolygon);
  }

  void _saveSnapshot() {
    _undoRedoManager.saveState(_polygonPoints);
  }

  void _notifyParent() {
    widget.onPolygonChanged(_polygonPoints);
    _notifyStateChanged();
  }

  void _notifyStateChanged() {
    widget.onStateChanged?.call(
      _currentMode,
      _undoRedoManager.canUndo,
      _undoRedoManager.canRedo,
      _polygonPoints.isNotEmpty,
    );
  }

  void setMode(ZoneMapMode mode) {
    setState(() {
      _currentMode = mode;
    });
    _notifyStateChanged();
  }

  void _handleMapTap(LatLng position) {
    if (_currentMode == ZoneMapMode.drawing) {
      _saveSnapshot();
      setState(() {
        _polygonPoints.add(position);
      });
      _notifyParent();
    } else if (_currentMode == ZoneMapMode.testingLocation) {
      widget.onTestLocation?.call(position);
    } else if (_currentMode == ZoneMapMode.addingPoint) {
      _insertPointNearEdge(position);
    }
  }

  void _insertPointNearEdge(LatLng position) {
    if (_polygonPoints.length < 3) return;

    int bestIndex = -1;
    double minDistance = double.infinity;

    LatLngPoint tapPoint = LatLngPoint(position.latitude, position.longitude);

    for (int i = 0; i < _polygonPoints.length; i++) {
      LatLng p1 = _polygonPoints[i];
      LatLng p2 = _polygonPoints[(i + 1) % _polygonPoints.length];

      LatLngPoint v = LatLngPoint(p1.latitude, p1.longitude);
      LatLngPoint w = LatLngPoint(p2.latitude, p2.longitude);

      double dist = ZonePolygonUtils.distanceToLineSegmentSquared(
        tapPoint,
        v,
        w,
      );
      if (dist < minDistance) {
        minDistance = dist;
        bestIndex = i;
      }
    }

    // Using a tight threshold in Lat/Lng space roughly corresponding to screen tap
    if (bestIndex != -1 && minDistance < 0.0001) {
      _saveSnapshot();
      setState(() {
        _polygonPoints.insert(bestIndex + 1, position);
      });
      _notifyParent();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please tap closer to an existing edge.')),
      );
    }
  }

  void _handleMarkerDragEnd(int index, LatLng newPosition) {
    _saveSnapshot();
    setState(() {
      _polygonPoints[index] = newPosition;
    });
    _notifyParent();
  }

  void _handleMarkerTap(int index) {
    if (_currentMode == ZoneMapMode.deletingPoint) {
      if (_polygonPoints.length <= 3) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('A polygon must contain at least 3 points.'),
          ),
        );
        return;
      }
      _saveSnapshot();
      setState(() {
        _polygonPoints.removeAt(index);
      });
      _notifyParent();
    }
  }

  Set<Marker> _buildMarkers() {
    Set<Marker> markers = {};

    // Show markers for existing zones (just at their first point to show the name)
    if (widget.existingZones != null) {
      for (var zone in widget.existingZones!) {
        if (zone.polygon.isNotEmpty) {
          final firstPoint = LatLng(
            zone.polygon.first['lat']!,
            zone.polygon.first['lng']!,
          );
          markers.add(
            Marker(
              markerId: MarkerId('existing_zone_${zone.id}'),
              position: firstPoint,
              infoWindow: InfoWindow(
                title: zone.name,
                snippet: 'Code: ${zone.code ?? 'N/A'}',
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueOrange,
              ),
            ),
          );
        }
      }
    }

    if (_currentMode == ZoneMapMode.idle ||
        _currentMode == ZoneMapMode.testingLocation) {
      return markers;
    }

    for (int i = 0; i < _polygonPoints.length; i++) {
      markers.add(
        Marker(
          markerId: MarkerId('zone_vertex_$i'),
          position: _polygonPoints[i],
          draggable: _currentMode == ZoneMapMode.editing,
          onDragEnd: (newPosition) => _handleMarkerDragEnd(i, newPosition),
          onTap: () => _handleMarkerTap(i),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            _currentMode == ZoneMapMode.deletingPoint
                ? BitmapDescriptor.hueRed
                : BitmapDescriptor.hueBlue,
          ),
        ),
      );
    }
    return markers;
  }

  Set<Polygon> _buildPolygons() {
    Set<Polygon> polygons = {};

    // Render existing zones
    if (widget.existingZones != null) {
      for (var zone in widget.existingZones!) {
        if (zone.polygon.isNotEmpty) {
          polygons.add(
            Polygon(
              polygonId: PolygonId('existing_poly_${zone.id}'),
              points:
                  zone.polygon
                      .map((p) => LatLng(p['lat']!, p['lng']!))
                      .toList(),
              strokeColor: Colors.orange,
              strokeWidth: 2,
              fillColor: Colors.orange.withOpacity(0.1),
            ),
          );
        }
      }
    }

    if (_polygonPoints.isNotEmpty) {
      polygons.add(
        Polygon(
          polygonId: const PolygonId('custom_polygon'),
          points: _polygonPoints,
          strokeColor: Colors.blue,
          strokeWidth: 2,
          fillColor:
              _polygonPoints.length >= 3
                  ? Colors.blue.withOpacity(0.3)
                  : Colors.transparent,
        ),
      );
    }
    return polygons;
  }

  void fitToPolygon() async {
    if (_polygonPoints.isEmpty) return;
    final GoogleMapController controller = await _controller.future;

    double minLat = _polygonPoints.first.latitude;
    double maxLat = _polygonPoints.first.latitude;
    double minLng = _polygonPoints.first.longitude;
    double maxLng = _polygonPoints.first.longitude;

    for (var p in _polygonPoints) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    controller.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        50.0,
      ),
    );
  }

  void clearPolygon() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Clear Boundary?'),
            content: const Text(
              'This will remove the current unsaved boundary.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _saveSnapshot();
                  setState(() {
                    _polygonPoints.clear();
                  });
                  _notifyParent();
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text(
                  'Clear',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
    );
  }

  void undo() {
    final prevState = _undoRedoManager.undo(_polygonPoints);
    if (prevState != null) {
      setState(() {
        _polygonPoints = prevState;
      });
      _notifyParent();
    }
  }

  void redo() {
    final nextState = _undoRedoManager.redo(_polygonPoints);
    if (nextState != null) {
      setState(() {
        _polygonPoints = nextState;
      });
      _notifyParent();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GoogleMap(
          mapType: MapType.hybrid,
          initialCameraPosition: _kDefaultPosition,
          onMapCreated: (GoogleMapController controller) {
            _controller.complete(controller);
            if (_polygonPoints.isNotEmpty) {
              Future.delayed(const Duration(milliseconds: 500), fitToPolygon);
            }
          },
          onTap: _handleMapTap,
          markers: _buildMarkers(),
          polygons: _buildPolygons(),
        ),
        if (widget.testResult != null &&
            _currentMode == ZoneMapMode.testingLocation)
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  widget.testResult!,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

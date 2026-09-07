import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:swiftclean_admin/MVVM/model/models/zone_model.dart';
import 'package:swiftclean_admin/MVVM/utils/zone_polygon_utils.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';

class OverlapResult {
  final bool hasOverlap;
  final List<ZoneModel> overlappingZones;

  OverlapResult(this.hasOverlap, this.overlappingZones);
}

class ZoneService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collectionPath = 'zones';

  // Read all zones
  Stream<List<ZoneModel>> streamAllZones() {
    return _firestore.collection(_collectionPath).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => ZoneModel.fromFirestore(doc)).toList();
    });
  }

  Future<List<ZoneModel>> getAllZones() async {
    final snapshot = await _firestore.collection(_collectionPath).get();
    return snapshot.docs.map((doc) => ZoneModel.fromFirestore(doc)).toList();
  }

  Future<List<ZoneModel>> getActiveZones() async {
    final snapshot = await _firestore
        .collection(_collectionPath)
        .where('active', isEqualTo: true)
        .get();
    return snapshot.docs.map((doc) => ZoneModel.fromFirestore(doc)).toList();
  }

  Future<ZoneModel?> getZoneById(String id) async {
    final doc = await _firestore.collection(_collectionPath).doc(id).get();
    if (doc.exists) {
      return ZoneModel.fromFirestore(doc);
    }
    return null;
  }

  String? get _currentUserId => FirebaseAuth.instance.currentUser?.uid;

  // Create Zone
  Future<void> addZone(ZoneModel zone) async {
    final Map<String, dynamic> data = zone.toFirestore();
    data['createdAt'] = FieldValue.serverTimestamp();
    data['createdBy'] = _currentUserId;
    
    await _firestore.collection(_collectionPath).add(data);
  }

  // Update Zone
  Future<void> updateZone(String id, ZoneModel zone) async {
    final Map<String, dynamic> data = zone.toFirestore();
    data['updatedAt'] = FieldValue.serverTimestamp();
    data['updatedBy'] = _currentUserId;

    await _firestore.collection(_collectionPath).doc(id).update(data);
  }

  // Delete Zone (Soft Delete by deactivating, but providing hard delete too)
  Future<void> deactivateZone(String id) async {
    await _firestore.collection(_collectionPath).doc(id).update({
      'active': false,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': _currentUserId,
    });
  }

  Future<void> deleteZone(String id) async {
    await _firestore.collection(_collectionPath).doc(id).delete();
  }

  // Overlap Detection
  Future<OverlapResult> checkOverlap(List<Map<String, double>> newPolygon, {String? excludeZoneId}) async {
    final activeZones = await getActiveZones();
    List<ZoneModel> overlapping = [];

    List<LatLngPoint> newPolyPoints = newPolygon
        .map((p) => LatLngPoint(p['lat']!, p['lng']!))
        .toList();

    for (var zone in activeZones) {
      if (zone.id == excludeZoneId) continue;
      
      List<LatLngPoint> existingPolyPoints = zone.polygon
          .map((p) => LatLngPoint(p['lat']!, p['lng']!))
          .toList();

      if (_polygonsIntersect(newPolyPoints, existingPolyPoints)) {
        overlapping.add(zone);
      }
    }

    // Sort by priority ascending (1 = highest)
    overlapping.sort((a, b) => a.priority.compareTo(b.priority));

    return OverlapResult(overlapping.isNotEmpty, overlapping);
  }

  bool _polygonsIntersect(List<LatLngPoint> polyA, List<LatLngPoint> polyB) {
    if (polyA.isEmpty || polyB.isEmpty) return false;

    // Check if any vertex of A is in B
    for (var p in polyA) {
      if (ZonePolygonUtils.isPointInsidePolygon(p.latitude, p.longitude, polyB)) {
        return true;
      }
    }

    // Check if any vertex of B is in A
    for (var p in polyB) {
      if (ZonePolygonUtils.isPointInsidePolygon(p.latitude, p.longitude, polyA)) {
        return true;
      }
    }

    // Check edge intersections
    for (int i = 0; i < polyA.length; i++) {
      LatLngPoint a1 = polyA[i];
      LatLngPoint a2 = polyA[(i + 1) % polyA.length];

      for (int j = 0; j < polyB.length; j++) {
        LatLngPoint b1 = polyB[j];
        LatLngPoint b2 = polyB[(j + 1) % polyB.length];

        if (_edgesIntersect(a1, a2, b1, b2)) {
          return true;
        }
      }
    }

    return false;
  }

  bool _edgesIntersect(LatLngPoint p1, LatLngPoint q1, LatLngPoint p2, LatLngPoint q2) {
    int o1 = _orientation(p1, q1, p2);
    int o2 = _orientation(p1, q1, q2);
    int o3 = _orientation(p2, q2, p1);
    int o4 = _orientation(p2, q2, q1);

    if (o1 != o2 && o3 != o4) return true;

    // Special cases
    if (o1 == 0 && _onSegment(p1, p2, q1)) return true;
    if (o2 == 0 && _onSegment(p1, q2, q1)) return true;
    if (o3 == 0 && _onSegment(p2, p1, q2)) return true;
    if (o4 == 0 && _onSegment(p2, q1, q2)) return true;

    return false;
  }

  int _orientation(LatLngPoint p, LatLngPoint q, LatLngPoint r) {
    double val = (q.longitude - p.longitude) * (r.latitude - q.latitude) -
                 (q.latitude - p.latitude) * (r.longitude - q.longitude);
    if (val == 0) return 0; // collinear
    return (val > 0) ? 1 : 2; // clock or counterclock wise
  }

  bool _onSegment(LatLngPoint p, LatLngPoint q, LatLngPoint r) {
    return (q.latitude <= max(p.latitude, r.latitude) &&
            q.latitude >= min(p.latitude, r.latitude) &&
            q.longitude <= max(p.longitude, r.longitude) &&
            q.longitude >= min(p.longitude, r.longitude));
  }
}

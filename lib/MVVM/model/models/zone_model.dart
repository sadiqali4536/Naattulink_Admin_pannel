import 'package:cloud_firestore/cloud_firestore.dart';

class ZoneModel {
  final String id;
  final String name;
  final List<Map<String, double>> polygon;
  final int priority;
  final bool active;
  final String? code;
  final String? districtId;
  final String? districtName;
  final String? stateId;
  final String? stateName;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;
  final String? updatedBy;

  ZoneModel({
    required this.id,
    required this.name,
    required this.polygon,
    this.priority = 0,
    this.active = true,
    this.code,
    this.districtId,
    this.districtName,
    this.stateId,
    this.stateName,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.updatedBy,
  });

  factory ZoneModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    
    // Parse polygon safely
    List<Map<String, double>> parsedPolygon = [];
    final rawPolygon = data['polygon'];
    if (rawPolygon is List) {
      for (var point in rawPolygon) {
        if (point is Map) {
          final lat = point['lat'];
          final lng = point['lng'];
          if (lat is num && lng is num) {
            parsedPolygon.add({
              'lat': lat.toDouble(),
              'lng': lng.toDouble(),
            });
          }
        }
      }
    }

    return ZoneModel(
      id: doc.id,
      name: data['name']?.toString() ?? 'Unknown',
      polygon: parsedPolygon,
      priority: (data['priority'] as num?)?.toInt() ?? 0,
      active: data['active'] == true,
      code: data['code']?.toString(),
      districtId: data['districtId']?.toString(),
      districtName: data['districtName']?.toString(),
      stateId: data['stateId']?.toString(),
      stateName: data['stateName']?.toString(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      createdBy: data['createdBy']?.toString(),
      updatedBy: data['updatedBy']?.toString(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'polygon': polygon,
      'priority': priority,
      'active': active,
      if (code != null) 'code': code,
      if (districtId != null) 'districtId': districtId,
      if (districtName != null) 'districtName': districtName,
      if (stateId != null) 'stateId': stateId,
      if (stateName != null) 'stateName': stateName,
      if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
      if (updatedAt != null) 'updatedAt': Timestamp.fromDate(updatedAt!),
      if (createdBy != null) 'createdBy': createdBy,
      if (updatedBy != null) 'updatedBy': updatedBy,
    };
  }
}

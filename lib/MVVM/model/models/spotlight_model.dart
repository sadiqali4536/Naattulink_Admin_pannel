import 'package:cloud_firestore/cloud_firestore.dart';

enum CampaignType { product, service, category }

class SpotlightModel {
  final String id;
  final String title;
  final String subtitle;
  final String bannerImageUrl;
  final String imageFileId;
  final String imageProviderId;
  final CampaignType campaignType;
  final List<String> targetIds;
  final bool isActive;
  final int priority;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String createdBy;
  final String updatedBy;

  SpotlightModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.bannerImageUrl,
    required this.imageFileId,
    required this.imageProviderId,
    required this.campaignType,
    required this.targetIds,
    required this.isActive,
    required this.priority,
    required this.startDate,
    required this.endDate,
    required this.createdAt,
    required this.updatedAt,
    required this.createdBy,
    required this.updatedBy,
  });

  factory SpotlightModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    CampaignType parsedType;
    switch (data['campaignType']) {
      case 'SERVICE':
        parsedType = CampaignType.service;
        break;
      case 'CATEGORY':
        parsedType = CampaignType.category;
        break;
      case 'PRODUCT':
      default:
        parsedType = CampaignType.product;
        break;
    }

    return SpotlightModel(
      id: doc.id,
      title: data['title'] ?? '',
      subtitle: data['subtitle'] ?? '',
      bannerImageUrl: data['bannerImageUrl'] ?? '',
      imageFileId: data['imageFileId'] ?? '',
      imageProviderId: data['imageProviderId'] ?? '',
      campaignType: parsedType,
      targetIds: List<String>.from(data['targetIds'] ?? []),
      isActive: data['isActive'] ?? false,
      priority: data['priority'] ?? 1,
      startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (data['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: data['createdBy'] ?? '',
      updatedBy: data['updatedBy'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    String typeStr;
    switch (campaignType) {
      case CampaignType.product:
        typeStr = 'PRODUCT';
        break;
      case CampaignType.service:
        typeStr = 'SERVICE';
        break;
      case CampaignType.category:
        typeStr = 'CATEGORY';
        break;
    }

    return {
      'title': title,
      'subtitle': subtitle,
      'bannerImageUrl': bannerImageUrl,
      'imageFileId': imageFileId,
      'imageProviderId': imageProviderId,
      'campaignType': typeStr,
      'targetIds': targetIds,
      'isActive': isActive,
      'priority': priority,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdBy': createdBy,
      'updatedBy': updatedBy,
    };
  }
}

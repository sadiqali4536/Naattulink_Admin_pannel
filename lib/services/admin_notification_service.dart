import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:swiftclean_admin/core/config/api_config.dart';

/// Centralized notification service for NaattuLink Admin Panel.
///
/// Saves in-app notifications to Firestore `notifications` collection and
/// triggers FCM push delivery via [ApiConfig.notificationApiUrl].
/// Supports idempotency via [eventKey] to prevent duplicate notifications.
class AdminNotificationService {
  static final AdminNotificationService _instance =
      AdminNotificationService._internal();
  factory AdminNotificationService() => _instance;
  AdminNotificationService._internal();

  /// Sends an automatic notification (in-app + push).
  ///
  /// Returns `true` if the notification was queued/sent, `false` if skipped
  /// (e.g. duplicate [eventKey]) or failed.
  Future<bool> sendNotification({
    required String title,
    required String message,
    required String audience,
    String? targetUserId,
    String? imageUrl,
    String? deepLink,
    String? sourceModule,
    String? triggerEvent,
    String? eventKey,
    String priority = 'Normal',
  }) async {
    try {
      final notificationsRef =
          FirebaseFirestore.instance.collection('notifications');

      // Idempotency check: prevent duplicate notifications for the same eventKey
      if (eventKey != null && eventKey.isNotEmpty) {
        final existing = await notificationsRef
            .where('event_key', isEqualTo: eventKey)
            .limit(1)
            .get();
        if (existing.docs.isNotEmpty) {
          debugPrint(
            'AdminNotificationService: Skipping duplicate event_key=$eventKey',
          );
          return false;
        }
      }

      final notificationData = <String, dynamic>{
        'title': title,
        'message': message,
        'audience': audience,
        'notification_channel': 'push',
        'status': 'pending',
        'created_at': FieldValue.serverTimestamp(),
        'priority': priority,
        if (targetUserId != null && targetUserId.isNotEmpty)
          'target_user_id': targetUserId,
        if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
        if (deepLink != null && deepLink.isNotEmpty) 'deep_link': deepLink,
        if (sourceModule != null && sourceModule.isNotEmpty)
          'source_module': sourceModule,
        if (triggerEvent != null && triggerEvent.isNotEmpty)
          'trigger_event': triggerEvent,
        if (eventKey != null && eventKey.isNotEmpty) 'event_key': eventKey,
      };

      final docRef = await notificationsRef.add(notificationData);

      final user = FirebaseAuth.instance.currentUser;
      final idToken = await user?.getIdToken();
      if (idToken == null) {
        debugPrint(
          'AdminNotificationService: No auth token; saved in-app only.',
        );
        return true;
      }

      final response = await http
          .post(
            Uri.parse(ApiConfig.notificationApiUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode({'notificationId': docRef.id}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        debugPrint(
          'AdminNotificationService: Push API returned ${response.statusCode}: ${response.body}',
        );
      }

      return true;
    } catch (e) {
      debugPrint('AdminNotificationService error: $e');
      return false;
    }
  }
}

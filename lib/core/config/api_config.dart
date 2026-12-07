import 'package:flutter/foundation.dart';

/// Centralized API configuration for NaattuLink Admin Panel.
///
/// Keeps translation, notification, and ImageKit endpoints cleanly separated,
/// with dedicated production vs local development URLs.
class ApiConfig {
  // Base URLs
  static const String productionBaseUrl =
      'https://naattulink-backend-sadiqalis-projects.vercel.app';
  static const String localBaseUrl = 'http://localhost:3000';

  /// Whether the app is currently running in local development mode.
  /// When deployed to production (e.g. Firebase Hosting or Vercel Web), kReleaseMode is true
  /// and [useLocalBackend] defaults to false.
  static bool useLocalBackend = false;

  /// Active base URL based on environment configuration.
  static String get activeBaseUrl =>
      useLocalBackend ? localBaseUrl : productionBaseUrl;

  // ── ImageKit API ──
  static const String imageKitApi = '$productionBaseUrl/api/imagekit';

  // ── Translation API ──
  static const String translationProductionUrl =
      '$productionBaseUrl/api/translate';
  static const String translationLocalUrl = '$localBaseUrl/api/translate';

  static String get translationApiUrl =>
      useLocalBackend ? translationLocalUrl : translationProductionUrl;

  // ── Notification API ──
  static const String notificationProductionUrl =
      '$productionBaseUrl/api/send-notification';
  static const String notificationLocalUrl =
      '$localBaseUrl/api/send-notification';

  static String get notificationApiUrl =>
      useLocalBackend ? notificationLocalUrl : notificationProductionUrl;
}

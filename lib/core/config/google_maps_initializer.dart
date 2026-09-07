import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:universal_html/html.dart' as html;

class GoogleMapsInitializer {
  /// Fetches the Google Maps API key from Firestore and injects it into the DOM.
  /// Only runs on Flutter Web.
  static Future<void> initialize() async {
    if (!kIsWeb) return;

    try {
      // 1. Fetch key from Firestore
      // Make sure you create a document in your Firestore database:
      // Collection: 'config'
      // Document: 'api_keys'
      // Field: 'google_maps_key' (String)
      final doc =
          await FirebaseFirestore.instance
              .collection('config')
              .doc('api_keys')
              .get();

      if (!doc.exists) {
        debugPrint(
          'Google Maps API Key document not found. Creating it now...',
        );
        await FirebaseFirestore.instance
            .collection('config')
            .doc('api_keys')
            .set({
              'google_maps_key': 'AIzaSyAvYHW2X59FfLZyBYbqGiO4DCO8ez1B2TY',
            }, SetOptions(merge: true));

        debugPrint('Document created successfully!');
      }

      // Fetch again to ensure we have the latest data
      final updatedDoc =
          await FirebaseFirestore.instance
              .collection('config')
              .doc('api_keys')
              .get();
      final apiKey = updatedDoc.data()?['google_maps_key'] as String?;

      if (apiKey == null || apiKey.isEmpty) {
        debugPrint('Google Maps API Key is empty in Firestore.');
        return;
      }

      // 2. Dynamically inject the script into the web page
      final completer = Completer<void>();

      final script =
          html.ScriptElement()
            ..src =
                'https://maps.googleapis.com/maps/api/js?key=$apiKey&libraries=places,drawing,geometry'
            ..type = 'text/javascript'
            ..async = true
            ..onLoad.listen((_) {
              completer.complete();
            })
            ..onError.listen((_) {
              completer.completeError('Failed to load Google Maps script');
            });

      html.document.head?.append(script);

      // Wait until the script has finished loading
      await completer.future;
      debugPrint('Google Maps script injected successfully from Firestore.');
    } catch (e) {
      debugPrint('Error initializing Google Maps from Firestore: $e');
    }
  }
}

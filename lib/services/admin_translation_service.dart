import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:swiftclean_admin/core/config/api_config.dart';

enum TranslationStatus {
  pending,
  processing,
  completed,
  failed,
}

class AdminTranslationService {
  static final AdminTranslationService _instance = AdminTranslationService._internal();
  factory AdminTranslationService() => _instance;
  AdminTranslationService._internal();

  // Local caching to avoid redundant calls: key = "${sourceLang}_${targetLang}_${text}"
  final Map<String, String> _cache = {};

  /// Translates a map of fields e.g. {'service_name': 'Washing Machine Technician', 'category': 'Laptops'}
  /// into supported languages: en, ml, hi.
  /// Uses the secure centralized backend endpoint, Firebase Cloud Functions, or client fallback.
  Future<Map<String, Map<String, String>>> translateFields({
    required Map<String, String> fields,
    String sourceLanguage = 'en',
    List<String> targetLanguages = const ['en', 'ml', 'hi'],
  }) async {
    // If no translatable fields, return empty
    if (fields.isEmpty) {
      return {
        for (var l in targetLanguages) l: {},
      };
    }

    final user = FirebaseAuth.instance.currentUser;
    final idToken = await user?.getIdToken();

    // 1. Primary: Configured Centralized Backend Endpoint (Production or Local per ApiConfig)
    final backendUrl = ApiConfig.translationApiUrl;
    try {
      final headers = {
        'Content-Type': 'application/json',
        if (idToken != null) 'Authorization': 'Bearer $idToken',
      };

      final body = jsonEncode({
        'fields': fields,
        'targetLanguages': targetLanguages,
        'sourceLanguage': sourceLanguage,
      });

      final response = await http
          .post(Uri.parse(backendUrl), headers: headers, body: body)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['translations'] is Map) {
          return _parseTranslationMap(data['translations'] as Map, fields);
        }
      } else {
        debugPrint(
          'Translation backend returned status ${response.statusCode}: ${response.body}',
        );
      }
    } catch (httpError) {
      debugPrint('HTTP translate endpoint error for $backendUrl: $httpError');
    }

    // 2. Secondary: Firebase Cloud Functions onCall 'translateContent'
    try {
      if (user != null) {
        final callable = FirebaseFunctions.instance.httpsCallable('translateContent');
        final response = await callable.call<Map<dynamic, dynamic>>({
          'fields': fields,
          'targetLanguages': targetLanguages,
          'sourceLanguage': sourceLanguage,
        }).timeout(const Duration(seconds: 10));

        if (response.data['success'] == true && response.data['translations'] is Map) {
          final rawTranslations = response.data['translations'] as Map;
          return _parseTranslationMap(rawTranslations, fields);
        }
      }
    } catch (cfError) {
      debugPrint('Cloud Functions translate error (falling back to direct): $cfError');
    }

    // 3. Fallback: Google Translate service direct call with in-memory caching
    return await _clientDirectTranslate(fields, sourceLanguage, targetLanguages);
  }

  Map<String, Map<String, String>> _parseTranslationMap(
    Map rawMap,
    Map<String, String> originalFields,
  ) {
    final Map<String, Map<String, String>> result = {};

    for (var langKey in ['en', 'ml', 'hi']) {
      final Map<String, String> langData = {};
      final rawLang = rawMap[langKey];
      if (rawLang is Map) {
        rawLang.forEach((k, v) {
          langData[k.toString()] = v?.toString() ?? '';
        });
      } else if (langKey == 'en') {
        langData.addAll(originalFields);
      }
      result[langKey] = langData;
    }

    return result;
  }

  /// Direct client fallback in case all backend proxies are unreachable
  Future<Map<String, Map<String, String>>> _clientDirectTranslate(
    Map<String, String> fields,
    String sourceLang,
    List<String> targetLanguages,
  ) async {
    final Map<String, Map<String, String>> result = {
      for (var l in targetLanguages) l: <String, String>{},
    };

    for (var entry in fields.entries) {
      final key = entry.key;
      final text = entry.value.trim();

      for (var targetLang in targetLanguages) {
        if (targetLang.toLowerCase() == sourceLang.toLowerCase()) {
          result[targetLang]![key] = text;
          continue;
        }

        final cacheKey = '${sourceLang}_${targetLang}_$text';
        if (_cache.containsKey(cacheKey)) {
          result[targetLang]![key] = _cache[cacheKey]!;
          continue;
        }

        try {
          final uri = Uri.parse(
            'https://translate.googleapis.com/translate_a/single?client=gtx&sl=${Uri.encodeComponent(sourceLang)}&tl=${Uri.encodeComponent(targetLang)}&dt=t&q=${Uri.encodeComponent(text)}',
          );
          final res = await http.get(uri).timeout(const Duration(seconds: 8));
          if (res.statusCode == 200) {
            final data = jsonDecode(res.body);
            if (data is List && data.isNotEmpty && data[0] is List) {
              final chunks = (data[0] as List)
                  .map((c) => c != null && c is List && c.isNotEmpty ? c[0].toString() : '')
                  .join('');
              final translated = chunks.isNotEmpty ? chunks : text;
              _cache[cacheKey] = translated;
              result[targetLang]![key] = translated;
              continue;
            }
          }
        } catch (e) {
          debugPrint('Client fallback translate failed for $key: $e');
        }

        // Default fallback to original
        result[targetLang]![key] = text;
      }
    }

    return result;
  }
}

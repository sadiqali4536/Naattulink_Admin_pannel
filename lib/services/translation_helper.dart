/// Reusable helper function to get translated field with fallback to English,
/// then to root-level document data.
String getTranslatedField(
  Map<String, dynamic> data,
  String field, [
  String selectedLanguage = 'en',
]) {
  final translations = data['translations'];

  if (translations is Map) {
    final languageData = translations[selectedLanguage];
    if (languageData is Map) {
      final value = languageData[field];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }

    final englishData = translations['en'];
    if (englishData is Map) {
      final value = englishData[field];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
  }

  final rootValue = data[field];
  if (rootValue != null && rootValue.toString().trim().isNotEmpty) {
    return rootValue.toString();
  }

  if (field == 'name') {
    return (data['productName'] ?? data['service_name'] ?? data['title'] ?? '').toString();
  } else if (field == 'productName' || field == 'service_name') {
    return (data['name'] ?? data['title'] ?? '').toString();
  }

  return '';
}


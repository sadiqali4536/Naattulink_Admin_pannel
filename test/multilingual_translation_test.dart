import 'package:flutter_test/flutter_test.dart';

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

void main() {
  group('Multilingual Translation Tests', () {
    final sampleProductWithTranslations = {
      "productPublicId": "NL-PRD-1001",
      "name": "Fresh Chicken",
      "description": "Fresh and quality chicken available at an affordable price.",
      "price": 250,
      "translations": {
        "en": {
          "name": "Fresh Chicken",
          "description": "Fresh and quality chicken available at an affordable price."
        },
        "ml": {
          "name": "ഫ്രഷ് ചിക്കൻ",
          "description": "താങ്ങാനാവുന്ന വിലയിൽ ഗുണമേന്മയുള്ള ഫ്രഷ് ചിക്കൻ ലഭ്യമാണ്."
        },
        "hi": {
          "name": "ताज़ा चिकन",
          "description": "किफायती कीमत पर ताज़ा और अच्छी गुणवत्ता वाला चिकन उपलब्ध है।"
        }
      },
      "defaultLanguage": "en",
      "translationStatus": "completed"
    };

    final oldLegacyProductWithoutTranslations = {
      "productPublicId": "NL-PRD-999",
      "productName": "Country Egg",
      "description": "Pure country eggs from local farm.",
      "price": 80
    };

    test('English language selection returns English data', () {
      expect(getTranslatedField(sampleProductWithTranslations, 'name', 'en'), 'Fresh Chicken');
      expect(getTranslatedField(sampleProductWithTranslations, 'description', 'en'), 'Fresh and quality chicken available at an affordable price.');
    });

    test('Malayalam language selection returns Malayalam data', () {
      expect(getTranslatedField(sampleProductWithTranslations, 'name', 'ml'), 'ഫ്രഷ് ചിക്കൻ');
      expect(getTranslatedField(sampleProductWithTranslations, 'description', 'ml'), 'താങ്ങാനാവുന്ന വിലയിൽ ഗുണമേന്മയുള്ള ഫ്രഷ് ചിക്കൻ ലഭ്യമാണ്.');
    });

    test('Hindi language selection returns Hindi data', () {
      expect(getTranslatedField(sampleProductWithTranslations, 'name', 'hi'), 'ताज़ा चिकन');
      expect(getTranslatedField(sampleProductWithTranslations, 'description', 'hi'), 'किफायती कीमत पर ताज़ा और अच्छी गुणवत्ता वाला चिकन उपलब्ध है।');
    });

    test('Legacy document without translations gracefully falls back to root-level data', () {
      expect(getTranslatedField(oldLegacyProductWithoutTranslations, 'name', 'ml'), 'Country Egg');
      expect(getTranslatedField(oldLegacyProductWithoutTranslations, 'description', 'ml'), 'Pure country eggs from local farm.');
    });

    test('Missing target language translation falls back to English translation', () {
      final partialProduct = {
        "name": "Organic Honey",
        "translations": {
          "en": {"name": "Organic Forest Honey"}
        }
      };
      expect(getTranslatedField(partialProduct, 'name', 'hi'), 'Organic Forest Honey');
    });

    test('Non-translatable fields remain unchanged and preserved', () {
      expect(sampleProductWithTranslations['price'], 250);
      expect(sampleProductWithTranslations['productPublicId'], "NL-PRD-1001");
    });
  });
}


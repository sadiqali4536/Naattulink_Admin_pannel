import 'package:flutter_test/flutter_test.dart';
import 'package:swiftclean_admin/MVVM/view/pages.dart/Settings/preferences_settings.dart';

const androidKeys = [
  'android_compatibility_version',
  'android_review_version',
];
const iosKeys = ['ios_compatibility_version', 'ios_review_version'];

void main() {
  group('compatibility version reading priority', () {
    test('new field populated -> display new value', () {
      expect(
        configStringValue(
          {'android_compatibility_version': '2.0.0', 'android_review_version': '1.0.0'},
          androidKeys,
        ),
        '2.0.0',
      );
      expect(
        configStringValue(
          {'ios_compatibility_version': '2.0.0', 'ios_review_version': '1.0.0'},
          iosKeys,
        ),
        '2.0.0',
      );
    });

    test('only legacy field populated -> display legacy value', () {
      expect(
        configStringValue({'android_review_version': '1.0.0'}, androidKeys),
        '1.0.0',
      );
      expect(
        configStringValue({'ios_review_version': '1.0.0'}, iosKeys),
        '1.0.0',
      );
    });

    test('both populated -> new value wins', () {
      expect(
        configStringValue(
          {'android_compatibility_version': '3.0.0', 'android_review_version': '1.0.0'},
          androidKeys,
        ),
        '3.0.0',
      );
    });

    test('new empty, legacy populated -> display legacy value', () {
      expect(
        configStringValue(
          {'android_compatibility_version': '', 'android_review_version': '1.0.0'},
          androidKeys,
        ),
        '1.0.0',
      );
      expect(
        configStringValue(
          {'ios_compatibility_version': '', 'ios_review_version': '1.0.0'},
          iosKeys,
        ),
        '1.0.0',
      );
    });

    test('both empty/absent -> empty value', () {
      expect(configStringValue({}, androidKeys), '');
      expect(
        configStringValue(
          {'ios_compatibility_version': '', 'ios_review_version': ''},
          iosKeys,
        ),
        '',
      );
    });
  });

  group('compatibility version saving', () {
    Map<String, dynamic> build({
      String androidCompat = '1.0.1',
      String iosCompat = '1.0.1',
    }) => buildAppVersionSettingsMap(
      androidVersion: '1.2.0',
      iosVersion: '1.2.0',
      minAndroidVersion: '1.0.0',
      minIosVersion: '1.0.0',
      androidCompatibilityVersion: androidCompat,
      iosCompatibilityVersion: iosCompat,
      androidStoreUrl: 'https://play.example/app',
      iosStoreUrl: 'https://apps.example/app',
      forceUpdateAndroid: false,
      forceUpdateIos: false,
      optionalUpdateAndroid: false,
      optionalUpdateIos: false,
    );

    test('saving Android version does not modify iOS version', () {
      final before = build();
      final after = build(androidCompat: '9.9.9');
      expect(after['android_compatibility_version'], '9.9.9');
      expect(after['android_review_version'], '9.9.9');
      expect(
        after['ios_compatibility_version'],
        before['ios_compatibility_version'],
      );
      expect(after['ios_review_version'], before['ios_review_version']);
    });

    test('saving iOS version does not modify Android version', () {
      final before = build();
      final after = build(iosCompat: '9.9.9');
      expect(after['ios_compatibility_version'], '9.9.9');
      expect(after['ios_review_version'], '9.9.9');
      expect(
        after['android_compatibility_version'],
        before['android_compatibility_version'],
      );
      expect(after['android_review_version'], before['android_review_version']);
    });

    test('merge preserves unrelated fields and legacy keys are kept', () {
      // Simulates SetOptions(merge: true) into the existing document.
      final existing = <String, dynamic>{
        'maintenance_mode': true,
        'show_payment_methods_android': false,
        'android_compatibility_version': '1.0.0',
        'android_review_version': '1.0.0',
        'unrelated_field': 'keep-me',
        ...build(),
      };
      final merged = {...existing, ...build(androidCompat: '2.0.0')};
      expect(merged['maintenance_mode'], isTrue);
      expect(merged['show_payment_methods_android'], isFalse);
      expect(merged['unrelated_field'], 'keep-me');
      expect(merged['android_compatibility_version'], '2.0.0');
      expect(merged['android_review_version'], '2.0.0');
    });

    test('compatibility fields are kept separate from latest/min fields', () {
      final map = build(androidCompat: '5.0.0', iosCompat: '6.0.0');
      expect(map['latest_version_android'], '1.2.0');
      expect(map['min_version_android'], '1.0.0');
      expect(map['android_compatibility_version'], '5.0.0');
      expect(map['ios_compatibility_version'], '6.0.0');
    });
  });
}

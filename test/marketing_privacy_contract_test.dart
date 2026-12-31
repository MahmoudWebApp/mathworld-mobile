import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('marketing SDKs and advertising identifiers stay excluded', () {
    final manifestText = File('pubspec.yaml').readAsStringSync();
    final lockText = File('pubspec.lock').readAsStringSync();
    final dependencies = '$manifestText\n$lockText';
    for (final name in ['firebase_analytics', 'google_mobile_ads',
      'facebook_app_events', 'facebook_pixel', 'clarity_flutter',
      'advertising_id', 'app_tracking_transparency']) {
      expect(RegExp('^\\s*$name\\s*:', multiLine: true)
          .hasMatch(dependencies), isFalse, reason: name);
    }
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    for (final name in ['com.google.android.gms.permission.AD_ID',
      'android.permission.ACCESS_ADSERVICES_AD_ID',
      'android.permission.ACCESS_ADSERVICES_ATTRIBUTION',
      'android.permission.ACCESS_ADSERVICES_TOPICS']) {
      expect(manifest, contains('android:name="$name" tools:node="remove"'));
    }
    expect(File('ios/Runner/Info.plist').readAsStringSync(),
        isNot(contains('NSUserTrackingUsageDescription')));
  });
  test('marketing privacy notice is bilingual', () {
    for (final locale in ['ar', 'en']) {
      final catalog = jsonDecode(File('assets/translations/$locale.json').readAsStringSync())
          as Map<String, dynamic>;
      expect(catalog['privacy_marketing_title'], isNotEmpty);
      expect(catalog['privacy_marketing_body'], isNotEmpty);
    }
  });
}

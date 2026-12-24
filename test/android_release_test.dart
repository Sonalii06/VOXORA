import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voxora/core/backend/backend_config.dart';

/// Guards Android settings that only fail on a real phone.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();

  test('the account link opens this app', () {
    final link = Uri.parse(BackendConfig.mobileRedirectUrl);

    expect(gradle, contains('applicationId = "${link.scheme}"'));
    expect(
      manifest,
      contains('android:scheme="${link.scheme}" android:host="${link.host}"'),
    );
  });

  test('only the sign-in library handles account links', () {
    expect(
      manifest,
      matches(
        RegExp(
          r'android:name="flutter_deeplinking_enabled"\s+android:value="false"',
        ),
      ),
    );
  });

  test('requests network and microphone access and nothing else', () {
    final permissions = RegExp(r'<uses-permission android:name="([^"]+)"')
        .allMatches(manifest)
        .map((match) => match.group(1));

    expect(permissions, [
      'android.permission.INTERNET',
      'android.permission.RECORD_AUDIO',
    ]);
  });

  test('refuses unencrypted traffic and device backups', () {
    expect(manifest, contains('android:usesCleartextTraffic="false"'));
    expect(manifest, contains('android:allowBackup="false"'));
  });

  test('can find speech services on Android 11 and newer', () {
    expect(manifest, contains('android.speech.RecognitionService'));
    expect(manifest, contains('android.intent.action.TTS_SERVICE'));
  });
}

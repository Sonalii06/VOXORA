# Building and releasing for Android

Set up the PC first: [WINDOWS-SETUP.md](WINDOWS-SETUP.md).

## Test build

```
flutter build apk --release --dart-define-from-file=config/voxora.json
```

The result is `build/app/outputs/flutter-apk/app-release.apk`. Without a
release key it is signed with the debug key: fine for installing yourself, not
accepted by Google Play. Each PC has its own debug key, so a build from another
PC cannot update an installed one; uninstall it first. GitHub builds behave the
same way, every time.

No Android tools? Push a `feature/` branch or open a pull request on GitHub.
The **Build** workflow makes the APK and attaches it to the run as
`voxora-apk`. It uses the VOXORA Supabase project unless repository variables
name another one.

## Release key (once)

`keytool` comes with Android Studio. In PowerShell:

```
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v -keystore voxora-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias voxora
```

Keep the file **outside** the project and back it up with its passwords: if it
is lost, the app can no longer be updated. Then create `android/key.properties`
(ignored by Git):

```
storeFile=C:/keys/voxora-release.jks
storePassword=...
keyAlias=voxora
keyPassword=...
```

Release builds now use this key automatically.

To sign GitHub builds too, add two repository secrets under **Settings >
Secrets and variables > Actions** (use the same password for store and key):
`ANDROID_KEYSTORE_PASSWORD`, and `ANDROID_KEYSTORE_BASE64`, which this copies:

```
[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\keys\voxora-release.jks")) | Set-Clipboard
```

Every build then has the same signature and updates in place.

For Google Play:

```
flutter build appbundle --release --dart-define-from-file=config/voxora.json
```

The result is `build/app/outputs/bundle/release/app-release.aab`. Raise
`version` in `pubspec.yaml` and `AppConstants.version` for every release.

## Installing

Copy the APK to the phone, open it, and allow installs from that source. Or,
with USB debugging on: `flutter install` or
`adb install -r build/app/outputs/flutter-apk/app-release.apk`. An APK signed
with a different key needs the old one uninstalled first.

Check the file you received: `Get-FileHash app-release.apk -Algorithm SHA256`.

## Before release

Work through [ANDROID_TESTING.md](ANDROID_TESTING.md) on a real phone.

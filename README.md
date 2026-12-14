# EduPortal Android App

Hybrid Flutter app for EduPortal (https://onlinecourse.clinomic.in).

- Native: login, role-based home (Admin / Faculty / Student), QR attendance scanner.
- Website pages open inside the app already logged in, with webcam (online exams),
  GPS (classroom attendance), file upload and file download support.
- Zoom / Google Meet links open in their own apps.

Website address is set in `lib/config.dart` (`kBaseUrl`).

## Option A - Build on GitHub (nothing to install)

1. Create a new **private** repository on GitHub, e.g. `eduportal-app`.
2. Upload all files of this folder (keep the `.github` folder).
3. Open the **Actions** tab -> **Build Android APK** -> **Run workflow** (it also runs on every push to `main`).
4. After about 8-10 minutes, open the finished run and download **EduPortal-APK** from **Artifacts**.
5. Unzip it and install `app-release.apk` on the phone (allow "Install unknown apps").

## Option B - Build on your computer

1. Install Flutter: https://docs.flutter.dev/get-started/install/windows/mobile
2. Install Android Studio and run `flutter doctor` until Android shows a green tick.
3. In this folder run:

```
flutter create --platforms=android --org com.clinomic --project-name eduportal .
flutter pub get
flutter build apk --release
```

4. In `android/app/build.gradle.kts` set `minSdk = 24` if the build asks for a higher minimum version.
5. The APK is at `build/app/outputs/flutter-apk/app-release.apk`.

## Before publishing on Play Store

- Create a signing key and a release signing config (the APK built above uses a debug key - fine for testing).
- Replace the default app icon (`android/app/src/main/res/mipmap-*`).
- Build an app bundle: `flutter build appbundle --release`.

# ArtisanHub — Installation Guide

## System requirements

- Windows 10/11, macOS, or Linux
- Flutter SDK 3.5 or newer (`flutter doctor` should be clean)
- Android Studio (Android emulator/device) and/or Xcode (iOS)
- Chrome (optional, for web debugging — Maps limited on web)
- Git (optional)

## Step-by-step

### 1. Get the source code

Open the `mobile_clients` folder in VS Code / Android Studio / Cursor.

### 2. Verify Flutter

```bash
flutter doctor
flutter --version
```

### 3. Install packages

```bash
cd mobile_clients
flutter pub get
```

### 4. Configure Firebase

Follow **[FIREBASE_SETUP.md](FIREBASE_SETUP.md)** completely:

1. Create Firebase project
2. Add Android/iOS apps
3. Download `google-services.json` → `android/app/`
4. Download `GoogleService-Info.plist` → `ios/Runner/`
5. Run `flutterfire configure` (or edit `lib/firebase/firebase_options.dart`)
6. Enable Email/Password auth
7. Create Firestore + Storage
8. Deploy rules: `firebase deploy --only firestore:rules,firestore:indexes,storage`
9. Create admin user document with `role: admin`

### 5. Maps (OpenStreetMap)

The application uses OpenStreetMap via `flutter_map`. No API key or extra setup is required.

### 6. Run on Android

```bash
flutter devices
flutter run
```

Or select a device in your IDE and press Run.

### 7. Run on iOS (macOS only)

```bash
cd ios
pod install
cd ..
flutter run
```

## First-run flow

1. Splash → Onboarding (first launch only)
2. Register as **Client** or **Artisan**
3. Artisans stay **pending** until an admin approves them
4. Login as admin to approve artisans and manage the platform

## Common issues

| Problem | Fix |
|---|---|
| Firebase Setup screen appears | Credentials missing — run `flutterfire configure` |
| Maps blank / crash | API key missing or Maps SDK not enabled |
| Build fails: google-services | Place `google-services.json` in `android/app/` |
| Permission denied in Firestore | Deploy `firestore/firestore.rules` |
| Artisan not in search | Admin must set artisan `status` to `approved` |
| `minSdk` / desugar errors | Project already sets minSdk ≥ 23 and core library desugaring |

## Build release APK (demo)

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

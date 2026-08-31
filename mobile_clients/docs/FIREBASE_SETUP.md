# ArtisanHub — Firebase Setup Guide

Follow these steps to connect the Flutter app to your Firebase project.

## 1. Create a Firebase project

1. Open [Firebase Console](https://console.firebase.google.com/).
2. Click **Add project** → name it `ArtisanHub` (or similar).
3. Disable Google Analytics if you do not need it (optional).
4. Create the project.

## 2. Register Android & iOS apps

### Android

1. Project Overview → **Add app** → Android.
2. Android package name: `com.artisanhub.artisan_hub`
3. Download `google-services.json`.
4. Place it at:

```
android/app/google-services.json
```

### iOS

1. Add an iOS app with your bundle ID (default: `com.artisanhub.artisanHub`).
2. Download `GoogleService-Info.plist`.
3. Place it at:

```
ios/Runner/GoogleService-Info.plist
```

## 3. Configure FlutterFire (recommended)

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

This overwrites `lib/firebase/firebase_options.dart` with real credentials.

**Manual alternative:** edit `lib/firebase/firebase_options.dart` and replace every `YOUR_*` placeholder with values from the Firebase Console.

## 4. Enable Authentication

1. Firebase Console → **Build** → **Authentication** → **Get started**.
2. Enable **Email/Password** sign-in provider.

### Create the admin account

1. Authentication → **Users** → **Add user**.
2. Email: `admin@artisanhub.com` (or your choice).
3. Set a strong password.
4. Copy the new user's **UID**.
5. In Firestore, create document `users/{UID}`:

```json
{
  "email": "admin@artisanhub.com",
  "fullName": "System Admin",
  "phone": "",
  "role": "admin",
  "photoUrl": null,
  "fcmToken": null,
  "isActive": true,
  "isSuspended": false,
  "createdAt": "<server timestamp>",
  "updatedAt": "<server timestamp>"
}
```

## 5. Create Firestore database

1. **Build** → **Firestore Database** → **Create database**.
2. Start in **production mode** (rules will be deployed next).
3. Choose a region close to your users (e.g. `europe-west` or `us-central1`).

### Deploy rules & indexes

Install Firebase CLI if needed:

```bash
npm install -g firebase-tools
firebase login
firebase use --add
```

From the project root:

```bash
firebase deploy --only firestore:rules,firestore:indexes,storage
```

## 6. Enable Firebase Storage

1. **Build** → **Storage** → **Get started**.
2. Deploy `firestore/storage.rules` (included in the command above).

## 7. Enable Cloud Messaging (FCM)

1. **Build** → **Cloud Messaging**.
2. For Android, no extra console step is required after `google-services.json`.
3. For iOS, upload an APNs key under Project Settings → Cloud Messaging.

## 8. OpenStreetMap

The app uses OpenStreetMap (`flutter_map`). No Google Maps API key or Google Cloud Console setup is needed for mapping.

## 9. Seed service categories

Categories auto-seed on first load via `CategoryProvider` from `AppConstants.defaultCategories`.  
Admins can also open **Manage Categories** → **Seed defaults**.

## 10. Firestore collections overview

| Collection | Purpose |
|---|---|
| `users` | Auth profile + role |
| `clients` | Client extended profile |
| `artisans` | Artisan business profile |
| `categories` | Service trades |
| `services` | Optional service listings |
| `bookings` | Booking requests & lifecycle |
| `reviews` | Ratings & reviews |
| `notifications` | In-app notifications |
| `conversations` | Chat threads |
| `conversations/{id}/messages` | Chat messages |
| `favorites` | Client favourite artisans |
| `availability` | Artisan weekly schedule |
| `portfolio` | Portfolio gallery items |
| `activity_logs` | Admin audit trail |
| `reports` | Reported reviews / abuse |

## 11. Test accounts (suggested)

| Role | How to create |
|---|---|
| Client | Register in-app as Client |
| Artisan | Register in-app as Artisan (awaits admin approval) |
| Admin | Create manually in Auth + `users` doc with `role: admin` |

## 12. Verify

```bash
flutter pub get
flutter run
```

If Firebase credentials are missing, the app shows **Firebase Setup** screen with instructions instead of crashing.

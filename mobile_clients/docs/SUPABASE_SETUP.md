# ArtisanHub Supabase + Firebase FCM Setup Guide

This guide provides step-by-step instructions to set up **Supabase** (for Authentication, PostgreSQL Database, and Media Storage) alongside **Firebase Cloud Messaging (FCM)** for push notifications in ArtisanHub.

---

## Architecture & Data Flow

```
┌──────────────────────────────┐
│       Flutter Client         │
│  (Supabase Auth + FCM SDK)   │
└──────────────┬───────────────┘
               │
       1. Auth / CRUD / Token
               │
               ▼
┌──────────────────────────────┐       2. DB Insert Trigger      ┌──────────────────────────────┐
│     Supabase PostgreSQL      ├────────────────────────────────►│   Supabase Edge Function     │
│ (users, bookings, etc. + RLS)│                                 │   (push-notification)        │
└──────────────────────────────┘                                 └──────────────┬───────────────┘
                                                                                │
                                                                       3. Push Notification
                                                                                │
                                                                                ▼
                                                                 ┌──────────────────────────────┐
                                                                 │   Firebase FCM Push Gateway  │
                                                                 └──────────────────────────────┘
```

---

## Step 1: Create and Configure Supabase Project

1. Go to [supabase.com](https://supabase.com) and sign in.
2. Click **New Project**, select an organization, and choose a project name (e.g. `artisan-hub`).
3. Set a strong **Database Password** and select your region.
4. Click **Create new project** and wait for provision completion.
5. In your project dashboard, navigate to **Project Settings → API**:
   - Copy the **Project URL** (e.g., `https://xyzcompany.supabase.co`).
   - Copy the **anon / public** API Key.

---

## Step 2: Run Database Schema & Triggers in Supabase SQL Editor

1. In your Supabase dashboard, click on **SQL Editor** in the left sidebar.
2. Click **New Query**.
3. Copy the entire contents of [`docs/SUPABASE_SCHEMA.sql`](SUPABASE_SCHEMA.sql) and paste it into the SQL Editor.
4. Replace `YOUR_PROJECT_REF` in line 374 with your Supabase Project Reference (e.g. `xyzcompany`).
5. Click **Run** to execute the script.

This automatically creates:
- **14 Tables**: `users`, `clients`, `artisans`, `categories`, `bookings`, `reviews`, `notifications`, `conversations`, `messages`, `favorites`, `availability`, `portfolio`, `activity_logs`, `reports`.
- **Sign-Up Trigger (`on_auth_user_created`)**: Automatically populates `public.users` when a user registers via Supabase Auth.
- **FCM Webhook Trigger (`on_notification_created`)**: Fires a `pg_net` request to the Edge Function whenever a notification row is inserted.
- **Row Level Security (RLS)** policies for all tables.
- **Public Storage Buckets**: `profile_images`, `portfolio`, `booking_images`, `review_photos`.

---

## Step 3: Deploy Supabase Edge Function for Push Notifications

1. Open your terminal in the project root directory (`mobile_clients`):
   ```bash
   cd mobile_clients/supabase
   npm install
   ```

2. Log in to your Supabase account in the terminal:
   ```bash
   npx supabase login
   ```

3. Link your project using your project reference `your-project-ref`:
   ```bash
   npx supabase link --project-ref your-project-ref
   ```

4. Set your Firebase Cloud Messaging Server Key secret in Supabase:
   ```bash
   npx supabase secrets set FIREBASE_SERVER_KEY="YOUR_FIREBASE_SERVER_KEY"
   ```

5. Deploy the `push-notification` Edge Function:
   ```bash
   npx supabase functions deploy push-notification --no-verify-jwt
   ```

---

## Step 4: Configure Firebase Cloud Messaging (FCM)

1. Go to [console.firebase.google.com](https://console.firebase.google.com).
2. Click **Add Project** and name it (e.g. `artisan-hub-fcm`).
3. Add your Android app package name (e.g. `com.example.artisan_hub`):
   - Download `google-services.json` and place it into `android/app/google-services.json`.
4. Add your iOS app bundle ID:
   - Download `GoogleService-Info.plist` and place it into `ios/Runner/GoogleService-Info.plist`.
5. Get your Firebase Server Key under **Project Settings → Cloud Messaging → Cloud Messaging API (Legacy)** or Service Account credentials.

---

## Step 5: Configure Credentials in Flutter App

Open [`lib/config/app_config.dart`](../lib/config/app_config.dart) and update credentials:

```dart
class AppConfig {
  static const String supabaseUrl = 'https://YOUR_SUPABASE_PROJECT_ID.supabase.co';
  static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
}
```

---

## Step 6: Full Authentication & Notification Flow

### Registration Flow
1. User registers via `AuthService.registerClient` or `AuthService.registerArtisan`.
2. Supabase Auth creates account in `auth.users`.
3. Trigger `on_auth_user_created` creates `public.users` row.
4. App creates profile details in `public.clients` or `public.artisans`.
5. Device requests FCM token via `NotificationService` and saves it in `public.users.fcm_token`.

### Booking & Notification Flow
1. Client requests a booking.
2. App inserts a row into `public.notifications` table.
3. PostgreSQL Trigger `on_notification_created` fires `pg_net` POST request to `push-notification` Edge Function.
4. Edge Function reads recipient's `fcm_token` from `public.users` and sends push notification payload to FCM.
5. Recipient receives push notification on mobile device!

---

## Step 7: Creating an Admin Account

1. Register a user in the app with email `admin@artisanhub.com`.
2. Go to **Supabase Dashboard → Table Editor → users**.
3. Edit the row for `admin@artisanhub.com` and set `role` to `'admin'`.
4. Log out and log back in to access the Admin Dashboard.

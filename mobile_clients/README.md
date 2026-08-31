# ArtisanHub

**Design and Development of a Mobile-Based Service Booking System that Connects Local Artisans with Clients**

ArtisanHub is a production-ready Flutter final-year project that connects clients with local artisans (plumbers, electricians, carpenters, painters, welders, mechanics, and many more). Clients can search, book, track, chat, and review. Artisans manage profiles, availability, bookings, portfolio, and earnings. Admins moderate users, categories, reviews, and analytics.

---

## Tech Stack

| Layer | Technology |
|---|---|
| Frontend | Flutter 3.x, Dart |
| State Management | Provider (MVVM) |
| Backend & Auth | Supabase Auth, Supabase PostgreSQL, Supabase Storage |
| Push Notifications | Firebase Cloud Messaging (FCM) + Supabase Edge Functions |
| Maps & Location | Google Maps, Geolocator, Geocoding |
| Architecture | Clean Architecture + Repository Pattern |

---

## Project Structure

```
lib/
├── main.dart / app.dart
├── config/          # AppConfig, constants
├── themes/          # Light/dark Material 3 themes
├── models/          # Domain models
├── services/        # Supabase, storage, location, notifications (FCM)
├── repositories/    # Data access layer
├── providers/       # ChangeNotifier view-models
├── screens/         # UI (auth, client, artisan, admin, shared)
├── widgets/         # Reusable UI components
├── routes/          # Named routing
└── utils/           # Validators, helpers, extensions
docs/                # Setup guides & SQL DDL schema
supabase/            # Edge functions & local package config
```

---

## Prerequisites

- Flutter SDK **3.5+** (tested on 3.44 / Dart 3.12)
- Node.js & npm (for Supabase CLI / Edge Functions)
- Supabase Project (free tier at [supabase.com](https://supabase.com))
- Firebase Project (for FCM push notification tokens)
- Google Maps API key

---

## Step-by-Step Backend & App Setup

### Step 1: Database Setup (Supabase SQL Editor)
1. Open your project at [supabase.com](https://supabase.com).
2. Go to **SQL Editor → New Query**.
3. Copy the contents of [`docs/SUPABASE_SCHEMA.sql`](docs/SUPABASE_SCHEMA.sql) and paste into the editor.
4. Replace `YOUR_PROJECT_REF` with your Supabase Project Reference (e.g. `xyzcompany`).
5. Click **Run**. This creates:
   - 14 PostgreSQL tables with indexes and Row Level Security (RLS) policies.
   - User creation trigger (`on_auth_user_created`) to sync Auth sign-ups to `public.users`.
   - Notification Webhook trigger (`on_notification_created`) to send push notifications.
   - Public storage buckets (`profile_images`, `portfolio`, `booking_images`, `review_photos`).

### Step 2: Push Notifications Edge Function Setup
1. In terminal:
   ```bash
   cd mobile_clients/supabase
   npm install
   npx supabase secrets set FIREBASE_SERVER_KEY="YOUR_FIREBASE_SERVER_KEY"
   npx supabase functions deploy push-notification --no-verify-jwt
   ```

### Step 3: Firebase FCM Configuration
1. Create a Firebase project at [console.firebase.google.com](https://console.firebase.google.com).
2. Android: Add `google-services.json` to `android/app/google-services.json`.
3. iOS: Add `GoogleService-Info.plist` to `ios/Runner/GoogleService-Info.plist`.

### Step 4: Flutter Credentials & Execution
1. Update credentials in `lib/config/app_config.dart`:
   ```dart
   static const String supabaseUrl = 'https://YOUR_SUPABASE_PROJECT_ID.supabase.co';
   static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
   ```
2. Run app:
   ```bash
   cd mobile_clients
   flutter pub get
   flutter run
   ```

---

## Authentication & Notification Connection Flow

1. **Sign Up / Login**: Users authenticate using `AuthService` via Supabase Auth (`supabase.auth.signUp`, `supabase.auth.signInWithPassword`).
2. **Profile Sync**: The `on_auth_user_created` trigger automatically creates a corresponding record in `public.users`.
3. **FCM Token Registration**: Upon sign in, `NotificationService` retrieves the FCM device token and saves it in `public.users.fcm_token`.
4. **Server-Side Push Notification**: When a booking status updates or message is sent, a row is inserted into `public.notifications`. The database trigger `on_notification_created` fires an HTTP POST to the `push-notification` Edge Function, which fetches the target user's `fcm_token` and delivers the push notification via Firebase FCM!

---

## Creating an Admin User

1. Register a user in the app with email `admin@artisanhub.com`.
2. Go to **Supabase Dashboard → Table Editor → users**.
3. Edit the row for `admin@artisanhub.com` and set `role` to `'admin'`.
4. Log out and log back in to access the Admin Panel.
5. Full details: [docs/SUPABASE_SETUP.md](docs/SUPABASE_SETUP.md).

---

## Service Categories (seeded)

Plumber, Electrician, Carpenter, Painter, Welder, Mechanic, POP Installer, Tiler, Bricklayer, Generator Technician, AC Technician, Solar Installer, Cleaner, Furniture Maker, Borehole Technician, Tailor, Fashion Designer, Hair Stylist, Makeup Artist, Phone Repair Technician, Computer Technician, Photographer, Event Decorator.

---

## Documentation

| Document | Description |
|---|---|
| [docs/SUPABASE_SETUP.md](docs/SUPABASE_SETUP.md) | Comprehensive setup guide for Supabase, Edge Functions & FCM |
| [docs/SUPABASE_SCHEMA.sql](docs/SUPABASE_SCHEMA.sql) | Full PostgreSQL DDL, triggers, and RLS policies |
| [docs/DATABASE_SCHEMA.md](docs/DATABASE_SCHEMA.md) | Table & column data dictionary |

---

## License

Academic / educational use. Configure your own Supabase, Firebase FCM, and Google Maps credentials before distribution.

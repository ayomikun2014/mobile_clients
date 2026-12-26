# ArtisanHub (`mobile_clients`)

A mobile service booking app connecting clients with local artisans, built with Flutter, Supabase, and Firebase Cloud Messaging.

## Features

- **Service Discovery:** Browse artisan categories, view profiles, ratings, and portfolios, and search nearby providers on an interactive map.
- **Bookings & Scheduling:** Book services, pick dates on a calendar, and track booking status.
- **Messaging & Notifications:** In-app conversations and push notifications via Firebase Cloud Messaging.

## Tech Stack

- **Frontend:** Flutter, Dart, Provider, `flutter_map`
- **Backend & Storage:** Supabase (PostgreSQL, Auth, Storage)
- **Push Notifications:** Firebase Cloud Messaging

## Setup

1. Navigate to the Flutter project directory and install dependencies:
   ```bash
   cd mobile_clients
   flutter pub get
   ```

2. Configure environment variables from the repository root (or inside `mobile_clients/`):
   ```bash
   cp ../.env.example .env
   ```
   Fill in your `SUPABASE_URL` and `SUPABASE_ANON_KEY` in `.env`.

3. For Android push notifications, copy the Firebase config template and add your own `google-services.json`:
   ```bash
   cp android/app/google-services.json.example android/app/google-services.json
   ```

4. Run the app:
   ```bash
   flutter run --dart-define-from-file=.env
   ```

# Push notifications — ArtisanHub + ArtisanLink

Both apps share one Supabase project and one Firebase project. Everything on the
app side is already wired; what follows is the configuration only you can do.

## How it works

```
either app writes a row  ->  public.notifications
                                   |
                          trigger trg_notify_push (pg_net)
                                   |
                     Edge Function  send-push
                                   |
                   looks up public.user_devices
                                   |
                        FCM HTTP v1  ->  the phone
```

One notification row reaches every device the person is signed into, across
both apps.

### About "one token for both apps"

A single FCM token **cannot** be shared between the two apps. A token identifies
one install of one Android package, and the packages differ:

| App | Package |
|---|---|
| ArtisanHub | `com.artisanhub.artisan_hub` |
| ArtisanLink | `com.msrs.mobile_service_recommender_system` |

What *is* shared is the **Firebase project**: register both packages in the same
project, and one service account then sends to both. That is why tokens live in
`user_devices` (one row per install) instead of the single `users.fcm_token`
column — otherwise whichever app signed in last would overwrite the other and
silently stop receiving pushes.

---

## Step 1 — Firebase project and apps

1. <https://console.firebase.google.com> → **Add project** (or open the existing one).
2. **Add app → Android**, package name `com.artisanhub.artisan_hub`.
   Download `google-services.json` → put it at
   `mobile_clients/android/app/google-services.json`.
3. **Add app → Android** again, package name
   `com.msrs.mobile_service_recommender_system`.
   Download that app's `google-services.json` → put it at
   `mobile_service_recommender_system/android/app/google-services.json`.

Each app gets **its own** `google-services.json`. Do not copy one into both.

No Dart edits are needed: on Android both apps now read this file natively at
startup. The Gradle plugin is applied only when the file exists, so the projects
still build before you add it.

## Step 2 — Service account for sending

1. Firebase Console → **Project settings → Service accounts**.
2. **Generate new private key** → downloads a JSON file. Keep it private; it is
   never shipped inside the apps.

## Step 3 — Database

Run in the Supabase SQL editor, from `docs/SUPABASE_SCHEMA.sql`:

- the `user_devices` table + its RLS policy
- the **notifications INSERT policy fix** (see the note below — without it no
  notification ever reaches the other party)
- `CREATE EXTENSION IF NOT EXISTS pg_net;`
- the `notify_push_on_notification()` function and `trg_notify_push` trigger,
  after replacing `<PROJECT_REF>` and `<SERVICE_ROLE_KEY>`

`<SERVICE_ROLE_KEY>` is under Supabase → Project Settings → API. It stays in the
database function, never in the apps.

> **The notifications policy fix matters.** The policy currently live only
> permits a row where `user_id = auth.uid()` — you can notify yourself and
> nobody else. Every "tell the other party" call in both apps was being rejected
> by RLS, and because those calls are best-effort the failure was swallowed and
> never surfaced. Until this is replaced, no push will be delivered to anyone.

## Step 4 — Deploy the Edge Function

From `mobile_clients/`:

```bash
supabase login
```

```bash
supabase link --project-ref <PROJECT_REF>
```

```bash
supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat /path/to/service-account.json)"
```

```bash
supabase functions deploy send-push --no-verify-jwt
```

## Step 5 — Check it end to end

1. Install both APKs, sign in, accept the notification prompt (Android 13+ asks
   at first launch).
2. Confirm the device registered:

```sql
select app, platform, updated_at from public.user_devices where user_id = '<uid>';
```

3. Book something from one app as a client. The artisan's phone should get the
   push, and tapping it should open that booking.

To test delivery on its own, insert a row directly:

```sql
insert into public.notifications (user_id, title, body, type, data)
values ('<uid>', 'Test', 'Push is working', 'system', '{}'::jsonb);
```

Function logs: Supabase Dashboard → Edge Functions → send-push → Logs.

---

## Android permissions

Already declared in both manifests — nothing to add:

| Permission | Why |
|---|---|
| `INTERNET` | Supabase + FCM |
| `ACCESS_NETWORK_STATE` | connectivity checks |
| `POST_NOTIFICATIONS` | required to show notifications on Android 13+ |
| `VIBRATE` | notification vibration |
| `RECEIVE_BOOT_COMPLETED` | scheduled/local notifications survive a reboot |
| `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` | maps, nearby artisans |
| `CAMERA`, `READ_MEDIA_IMAGES`, `READ_EXTERNAL_STORAGE` (≤32) | portfolio, booking and chat photos |
| `RECORD_AUDIO` (ArtisanHub) | voice search |

Both manifests also declare the FCM default channel and icon, which the system
uses for notifications that arrive while the app is not in the foreground:

| App | Channel id |
|---|---|
| ArtisanHub | `artisan_hub_notifications` |
| ArtisanLink | `artisanlink_default` |

These must stay in step with the channel each app creates in Dart and with
`channelFor()` in the Edge Function.

## Troubleshooting

| Symptom | Cause |
|---|---|
| Nothing arrives, `user_devices` is empty | The notification permission was denied, or Firebase failed to initialise — check for "Firebase FCM init warning" in `flutter logs`. |
| `user_devices` has rows, still nothing | The trigger or Edge Function is not deployed. Check the function logs. |
| Works in ArtisanHub only | The second app's `google-services.json` is missing or is a copy of the first. |
| Arrives but tapping does nothing | The payload had no `type`/`referenceId`; the app falls back to the notifications screen. |
| Stopped after a while | Token rotation. Both apps listen for refresh, so confirm `user_devices.updated_at` is moving. |

-- =============================================================================
-- CLEAR ACCOUNTS
--
-- DESTRUCTIVE AND IRREVERSIBLE. Deleting an account takes everything attached
-- to it: bookings, payments, messages, conversations, reviews, portfolio,
-- favourites, notifications, complaints and device registrations all cascade
-- from auth.users. There is no undo. Take a backup first
-- (Dashboard -> Database -> Backups) if any of it matters.
--
-- Read the note at the bottom before running: this will NOT fix push
-- notifications.
--
-- Pick ONE option. Run it in the Supabase SQL editor, which runs as postgres
-- and is allowed to touch auth.users.
-- =============================================================================


-- ── First, see what you would be deleting ────────────────────────────────────
SELECT role, count(*) AS accounts
FROM public.users
GROUP BY role
ORDER BY role;


-- ── OPTION A — delete the two test accounts only (safest) ────────────────────
-- Uncomment to run.
-- DELETE FROM auth.users
--  WHERE email IN ('testing5@gmail.com', 'testing3@gmail.com', 'testing@art.com');


-- ── OPTION B — delete every client and artisan, keep admins ──────────────────
-- This is usually what "clear the users" means: you keep the account you sign
-- into the admin panel with.
-- Uncomment to run.
-- DELETE FROM auth.users
--  WHERE id IN (
--      SELECT id FROM public.users WHERE role IN ('client', 'artisan')
--  );


-- ── OPTION C — delete every account, admins included ─────────────────────────
-- You will have to register again from scratch, including a new admin.
-- Uncomment to run.
-- DELETE FROM auth.users;


-- ── Optional: clear leftover rows not owned by any account ───────────────────
-- Cascade handles anything tied to a user. These are only worth running if you
-- also want the shared catalogue and app-wide content gone.
-- DELETE FROM public.announcements;
-- DELETE FROM public.categories;


-- ── Check the result ─────────────────────────────────────────────────────────
SELECT
    (SELECT count(*) FROM public.users)        AS users_left,
    (SELECT count(*) FROM public.bookings)     AS bookings_left,
    (SELECT count(*) FROM public.messages)     AS messages_left,
    (SELECT count(*) FROM public.notifications) AS notifications_left,
    (SELECT count(*) FROM public.user_devices) AS devices_left;


-- =============================================================================
-- WHY THIS WILL NOT FIX PUSH NOTIFICATIONS
--
-- fcm_token is NULL and user_devices is empty because no build that writes
-- them has been installed yet. Token registration runs on sign-in, and that
-- code shipped in the latest APKs — the ones built after the notification
-- permission fix. Every version installed on the phone before that never asked
-- for permission and never requested a token, so there was nothing to store.
--
-- Deleting rows cannot create a token. Fresh accounts on an old build will
-- leave fcm_token NULL exactly as before.
--
-- What actually populates it:
--   1. Install the latest APKs (uninstall the old ones first).
--   2. Sign in, and tap Allow on the notification prompt.
--   3. Re-check:  SELECT count(*) FROM public.user_devices;
--
-- Clearing accounts is fine if you want a clean slate for the presentation —
-- just do not expect it to change the notification behaviour.
-- =============================================================================

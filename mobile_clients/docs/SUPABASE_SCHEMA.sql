-- =============================================================================
-- ArtisanHub Supabase PostgreSQL Schema Definition
-- Run this entire script in your Supabase SQL Editor (supabase.com)
-- =============================================================================

-- Enable UUID & pg_net extensions if not already active
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_net";

-- -----------------------------------------------------------------------------
-- 1. USERS TABLE
-- Maps directly to auth.users created by Supabase Auth
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.users (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT NOT NULL,
    full_name TEXT NOT NULL DEFAULT '',
    phone TEXT DEFAULT '',
    role TEXT NOT NULL DEFAULT 'client', -- 'client', 'artisan', 'admin'
    photo_url TEXT,
    fcm_token TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    is_suspended BOOLEAN NOT NULL DEFAULT FALSE,
    -- Written by the companion ArtisanLink app, which keeps a single flat
    -- profile row per user rather than splitting into clients/artisans.
    address TEXT DEFAULT '',
    latitude FLOAT8,
    longitude FLOAT8,
    is_email_verified BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Safe to re-run. Additive only — ArtisanHub ignores these, ArtisanLink needs
-- them so both apps can share one `users` row per account.
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS address TEXT DEFAULT '';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS latitude FLOAT8;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS longitude FLOAT8;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS is_email_verified BOOLEAN NOT NULL DEFAULT FALSE;

-- -----------------------------------------------------------------------------
-- 2. CLIENTS TABLE
-- Additional client-specific profile details
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.clients (
    id UUID PRIMARY KEY REFERENCES public.users(id) ON DELETE CASCADE,
    full_name TEXT NOT NULL DEFAULT '',
    email TEXT NOT NULL,
    phone TEXT DEFAULT '',
    photo_url TEXT,
    address TEXT,
    city TEXT,
    state TEXT,
    latitude FLOAT8,
    longitude FLOAT8,
    total_bookings INT DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- -----------------------------------------------------------------------------
-- 3. ARTISANS TABLE
-- Professional artisan profiles
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.artisans (
    id UUID PRIMARY KEY REFERENCES public.users(id) ON DELETE CASCADE,
    full_name TEXT NOT NULL DEFAULT '',
    email TEXT NOT NULL,
    phone TEXT DEFAULT '',
    photo_url TEXT,
    business_name TEXT DEFAULT '',
    trade TEXT DEFAULT '',
    category_id TEXT DEFAULT '',
    service_description TEXT DEFAULT '',
    skills TEXT[] DEFAULT '{}',
    operating_areas TEXT[] DEFAULT '{}',
    years_of_experience INT DEFAULT 0,
    min_price FLOAT8,
    max_price FLOAT8,
    is_available BOOLEAN DEFAULT TRUE,
    is_verified BOOLEAN DEFAULT FALSE,
    status TEXT DEFAULT 'pending', -- 'pending', 'approved', 'rejected', 'suspended'
    rejection_reason TEXT,
    rating_avg FLOAT8 DEFAULT 0.0,
    rating_count INT DEFAULT 0,
    total_bookings INT DEFAULT 0,
    completed_bookings INT DEFAULT 0,
    total_earnings FLOAT8 DEFAULT 0,
    address TEXT,
    city TEXT,
    state TEXT,
    latitude FLOAT8,
    longitude FLOAT8,
    portfolio_urls TEXT[] DEFAULT '{}',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Safe to re-run against an existing database: adds columns the app writes
-- to but that were missing from earlier versions of this schema.
-- - portfolio_urls: written back to the artisan row after every portfolio
--   add/delete. Missing it caused the "Failed" error when uploading a
--   portfolio item (the image + portfolio row saved fine, but this
--   follow-up sync update was rejected with "column artisans.portfolio_urls
--   does not exist", which the UI then reported as an upload failure).
-- - total_earnings: written whenever an artisan completes a booking with a
--   final cost. Missing it broke booking completion the same way.
ALTER TABLE public.artisans ADD COLUMN IF NOT EXISTS portfolio_urls TEXT[] DEFAULT '{}';
ALTER TABLE public.artisans ADD COLUMN IF NOT EXISTS total_earnings FLOAT8 DEFAULT 0;
-- Bank details the artisan enters in settings; shown to a client who chooses
-- the Transfer option at checkout.
ALTER TABLE public.artisans ADD COLUMN IF NOT EXISTS bank_name TEXT DEFAULT '';
ALTER TABLE public.artisans ADD COLUMN IF NOT EXISTS bank_account_number TEXT DEFAULT '';
ALTER TABLE public.artisans ADD COLUMN IF NOT EXISTS bank_account_name TEXT DEFAULT '';
-- The service list an artisan manages (name, price, description per entry).
-- Stored as JSON because the list is edited as a whole from the app.
ALTER TABLE public.artisans ADD COLUMN IF NOT EXISTS services JSONB DEFAULT '[]'::jsonb;

-- -----------------------------------------------------------------------------
-- 4. CATEGORIES TABLE
-- Service trade categories (e.g. Plumber, Electrician)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.categories (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT DEFAULT '',
    icon_name TEXT DEFAULT '',
    photo_url TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    sort_order INT DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- -----------------------------------------------------------------------------
-- 5. BOOKINGS TABLE
-- Client to Artisan service booking requests
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.bookings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    client_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    artisan_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    category_id TEXT,
    service_name TEXT NOT NULL DEFAULT '',
    service_title TEXT DEFAULT '',
    client_name TEXT DEFAULT '',
    client_phone TEXT DEFAULT '',
    client_photo_url TEXT,
    artisan_name TEXT DEFAULT '',
    artisan_business_name TEXT DEFAULT '',
    artisan_phone TEXT DEFAULT '',
    trade TEXT DEFAULT '',
    description TEXT DEFAULT '',
    images TEXT[] DEFAULT '{}',
    date_time TIMESTAMPTZ NOT NULL,
    preferred_time TEXT DEFAULT '',
    address TEXT DEFAULT '',
    city TEXT DEFAULT '',
    state TEXT DEFAULT '',
    latitude FLOAT8,
    longitude FLOAT8,
    is_emergency BOOLEAN DEFAULT FALSE,
    status TEXT DEFAULT 'pending', -- 'pending', 'accepted', 'rejected', 'in_progress', 'completed', 'cancelled', 'rescheduled'
    price FLOAT8,
    cancellation_reason TEXT,
    rejection_reason TEXT,
    final_cost FLOAT8,
    -- Pending reschedule proposal. date_time/preferred_time above stay on the
    -- originally agreed slot until the other party accepts this proposal.
    rescheduled_date_time TIMESTAMPTZ,
    reschedule_time TEXT,
    reschedule_by UUID REFERENCES public.users(id) ON DELETE SET NULL,
    reschedule_prev_status TEXT,
    reschedule_note TEXT,
    -- Price negotiation. The artisan quotes `price`; the client may counter
    -- with `proposed_price`, which blocks payment until the artisan accepts
    -- (copying it into `price`) or declines (clearing it).
    proposed_price FLOAT8,
    proposed_price_by UUID REFERENCES public.users(id) ON DELETE SET NULL,
    -- 'unpaid' | 'awaiting_confirmation' (cash, artisan hasn't confirmed) | 'paid'
    payment_status TEXT NOT NULL DEFAULT 'unpaid',
    payment_method TEXT, -- 'online' | 'cash'
    paid_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    has_review BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Safe to re-run: columns the app writes that earlier schema versions lacked.
-- - reschedule_note: written whenever a reschedule is proposed.
-- - final_cost: the amount actually charged on completion. Previously the
--   app overwrote `price` with it and read it back from a `final_cost`
--   column that never existed, so BookingModel.finalCost was ALWAYS null —
--   which silently left the artisan Earnings screen permanently empty
--   (it filters on `finalCost != null`).
-- - reschedule_time / reschedule_by / reschedule_prev_status: the proposed
--   time slot, who proposed it, and the status to restore on accept/decline.
--   Without these a reschedule immediately overwrote the agreed date with no
--   way for the other party to accept or reject it.
ALTER TABLE public.bookings ADD COLUMN IF NOT EXISTS reschedule_note TEXT;
ALTER TABLE public.bookings ADD COLUMN IF NOT EXISTS final_cost FLOAT8;
ALTER TABLE public.bookings ADD COLUMN IF NOT EXISTS reschedule_time TEXT;
ALTER TABLE public.bookings ADD COLUMN IF NOT EXISTS reschedule_by UUID REFERENCES public.users(id) ON DELETE SET NULL;
ALTER TABLE public.bookings ADD COLUMN IF NOT EXISTS reschedule_prev_status TEXT;
-- Price negotiation + payment state.
ALTER TABLE public.bookings ADD COLUMN IF NOT EXISTS proposed_price FLOAT8;
ALTER TABLE public.bookings ADD COLUMN IF NOT EXISTS proposed_price_by UUID REFERENCES public.users(id) ON DELETE SET NULL;
ALTER TABLE public.bookings ADD COLUMN IF NOT EXISTS payment_status TEXT NOT NULL DEFAULT 'unpaid';
ALTER TABLE public.bookings ADD COLUMN IF NOT EXISTS payment_method TEXT;
ALTER TABLE public.bookings ADD COLUMN IF NOT EXISTS paid_at TIMESTAMPTZ;

-- -----------------------------------------------------------------------------
-- 6. REVIEWS TABLE
-- Client reviews and ratings for completed artisan bookings
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.reviews (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    booking_id UUID NOT NULL REFERENCES public.bookings(id) ON DELETE CASCADE,
    client_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    artisan_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    client_name TEXT DEFAULT '',
    client_photo_url TEXT,
    rating FLOAT8 NOT NULL DEFAULT 5.0,
    comment TEXT DEFAULT '',
    photo_urls TEXT[] DEFAULT '{}',
    is_reported BOOLEAN DEFAULT FALSE,
    report_reason TEXT,
    is_hidden BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- -----------------------------------------------------------------------------
-- 7. NOTIFICATIONS TABLE
-- Real-time in-app notifications
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    type TEXT NOT NULL,
    reference_id TEXT,
    data JSONB DEFAULT '{}'::jsonb,
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- -----------------------------------------------------------------------------
-- 8. CONVERSATIONS TABLE
-- Chat conversation metadata between clients and artisans
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.conversations (
    id TEXT PRIMARY KEY,
    client_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    artisan_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    client_name TEXT DEFAULT '',
    artisan_name TEXT DEFAULT '',
    client_photo_url TEXT,
    artisan_photo_url TEXT,
    last_message TEXT DEFAULT '',
    last_message_time TIMESTAMPTZ DEFAULT NOW(),
    last_message_sender_id UUID,
    unread_count_client INT DEFAULT 0,
    unread_count_artisan INT DEFAULT 0,
    booking_id UUID REFERENCES public.bookings(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Safe to re-run: the app links a chat to the booking it was opened from.
ALTER TABLE public.conversations ADD COLUMN IF NOT EXISTS booking_id UUID REFERENCES public.bookings(id) ON DELETE SET NULL;

-- -----------------------------------------------------------------------------
-- 9. MESSAGES TABLE
-- Individual direct messages in conversations
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id TEXT NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
    sender_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    sender_name TEXT DEFAULT '',
    recipient_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    content TEXT NOT NULL DEFAULT '',
    image_url TEXT,
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Safe to re-run: every message send writes image_url (null when there's no
-- attachment) AND sender_name — without these columns NO message — text or
-- image — could ever be sent. The image_url fix alone wasn't enough because
-- sender_name was also missing; both are required together.
ALTER TABLE public.messages ADD COLUMN IF NOT EXISTS image_url TEXT;
ALTER TABLE public.messages ADD COLUMN IF NOT EXISTS sender_name TEXT DEFAULT '';

-- -----------------------------------------------------------------------------
-- 10. FAVORITES TABLE
-- Client bookmarked artisans
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.favorites (
    id TEXT PRIMARY KEY,
    client_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    artisan_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- -----------------------------------------------------------------------------
-- 11. AVAILABILITY TABLE
-- Artisan weekly work schedules and custom days off
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.availability (
    id UUID PRIMARY KEY REFERENCES public.users(id) ON DELETE CASCADE,
    weekly_schedule JSONB DEFAULT '{}'::jsonb,
    custom_days_off TEXT[] DEFAULT '{}',
    is_accepting_bookings BOOLEAN DEFAULT TRUE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- -----------------------------------------------------------------------------
-- 12. PORTFOLIO TABLE
-- Artisan past project photos and work history
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.portfolio (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    artisan_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    title TEXT NOT NULL DEFAULT '',
    description TEXT DEFAULT '',
    -- First image; kept because the column is NOT NULL and older rows use it.
    image_url TEXT NOT NULL,
    -- Every image on the item. One portfolio entry can show several photos.
    image_urls TEXT[] DEFAULT '{}',
    category_id TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Safe to re-run: a portfolio item can now carry several photos. Existing
-- rows keep working — the model falls back to the single `image_url`.
ALTER TABLE public.portfolio ADD COLUMN IF NOT EXISTS image_urls TEXT[] DEFAULT '{}';

-- -----------------------------------------------------------------------------
-- 13. ACTIVITY LOGS TABLE
-- Audit trail for security & administrative events
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.activity_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE,
    action TEXT NOT NULL,
    details JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- -----------------------------------------------------------------------------
-- 14. REPORTS TABLE
-- Content moderation and user complaint reports
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reporter_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    reported_user_id UUID REFERENCES public.users(id) ON DELETE CASCADE,
    review_id UUID REFERENCES public.reviews(id) ON DELETE CASCADE,
    reason TEXT NOT NULL,
    status TEXT DEFAULT 'pending',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- -----------------------------------------------------------------------------
-- 15. COMPLAINTS TABLE
-- 16. ANNOUNCEMENTS TABLE
-- Used by the companion ArtisanLink app's admin console. ArtisanHub does not
-- read these, but they live here so both apps share one schema definition.
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.complaints (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reporter_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    reporter_name TEXT DEFAULT '',
    against_user_id UUID REFERENCES public.users(id) ON DELETE CASCADE,
    subject TEXT NOT NULL DEFAULT '',
    description TEXT DEFAULT '',
    status TEXT NOT NULL DEFAULT 'open', -- 'open', 'resolved'
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    resolved_at TIMESTAMPTZ
);

-- -----------------------------------------------------------------------------
-- 17. PAYMENTS TABLE
-- One row per payment attempt against a booking. Used by both apps.
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    booking_id UUID NOT NULL REFERENCES public.bookings(id) ON DELETE CASCADE,
    client_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    artisan_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    amount FLOAT8 NOT NULL DEFAULT 0,
    -- 'online' settles immediately; 'cash' waits on the artisan to confirm.
    method TEXT NOT NULL DEFAULT 'online',
    -- For online payments: 'card' | 'transfer' | 'otp'.
    channel TEXT,
    -- 'pending' | 'success' | 'failed'
    status TEXT NOT NULL DEFAULT 'pending',
    reference TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    confirmed_at TIMESTAMPTZ,
    confirmed_by UUID REFERENCES public.users(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS public.announcements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title TEXT NOT NULL DEFAULT '',
    body TEXT NOT NULL DEFAULT '',
    admin_id UUID REFERENCES public.users(id) ON DELETE SET NULL,
    audience TEXT NOT NULL DEFAULT 'all', -- 'all', 'clients', 'artisans'
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- INDEXES FOR OPTIMAL QUERY PERFORMANCE
-- =============================================================================
CREATE INDEX IF NOT EXISTS idx_artisans_category ON public.artisans(category_id);
CREATE INDEX IF NOT EXISTS idx_artisans_status ON public.artisans(status);
CREATE INDEX IF NOT EXISTS idx_artisans_location ON public.artisans(latitude, longitude);
CREATE INDEX IF NOT EXISTS idx_bookings_client ON public.bookings(client_id);
CREATE INDEX IF NOT EXISTS idx_bookings_artisan ON public.bookings(artisan_id);
CREATE INDEX IF NOT EXISTS idx_bookings_status ON public.bookings(status);
CREATE INDEX IF NOT EXISTS idx_reviews_artisan ON public.reviews(artisan_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON public.notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_messages_conversation ON public.messages(conversation_id);
CREATE INDEX IF NOT EXISTS idx_favorites_client ON public.favorites(client_id);

-- =============================================================================
-- =============================================================================
-- AUTOMATIC TRIGGER FOR CREATING PUBLIC.USERS RECORD ON SUPABASE SIGN-UP
-- =============================================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    user_role TEXT;
    user_full_name TEXT;
BEGIN
    user_full_name := COALESCE(NEW.raw_user_meta_data->>'full_name', '');
    user_role := COALESCE(NEW.raw_user_meta_data->>'role', 'client');

    -- Insert or update user in public.users
    INSERT INTO public.users (id, email, full_name, role)
    VALUES (NEW.id, NEW.email, user_full_name, user_role)
    ON CONFLICT (id) DO UPDATE SET
        email = EXCLUDED.email,
        full_name = EXCLUDED.full_name,
        role = EXCLUDED.role;

    -- Insert into clients or artisans table automatically
    IF user_role = 'client' THEN
        INSERT INTO public.clients (id, email, full_name)
        VALUES (NEW.id, NEW.email, user_full_name)
        ON CONFLICT (id) DO NOTHING;
    ELSIF user_role = 'artisan' THEN
        INSERT INTO public.artisans (id, email, full_name)
        VALUES (NEW.id, NEW.email, user_full_name)
        ON CONFLICT (id) DO NOTHING;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- =============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- =============================================================================
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.clients ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.artisans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bookings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.favorites ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.availability ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.portfolio ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.activity_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.complaints ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.announcements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;

-- Clean up existing policies before recreating to allow safe script re-execution
DROP POLICY IF EXISTS "Public categories are viewable by all" ON public.categories;
DROP POLICY IF EXISTS "Admins can manage categories" ON public.categories;
DROP POLICY IF EXISTS "Approved artisans are viewable by all" ON public.artisans;
DROP POLICY IF EXISTS "Public user profiles are viewable by authenticated users" ON public.users;
DROP POLICY IF EXISTS "Users can update own profile" ON public.users;
DROP POLICY IF EXISTS "Users can insert own profile" ON public.users;
DROP POLICY IF EXISTS "Users can manage own profile" ON public.users;
DROP POLICY IF EXISTS "Clients can view client profiles" ON public.clients;
DROP POLICY IF EXISTS "Clients can manage own profile" ON public.clients;
DROP POLICY IF EXISTS "Artisans can manage own profile" ON public.artisans;
DROP POLICY IF EXISTS "Users can view relevant bookings" ON public.bookings;
DROP POLICY IF EXISTS "Clients can create bookings" ON public.bookings;
DROP POLICY IF EXISTS "Involved users can update bookings" ON public.bookings;
DROP POLICY IF EXISTS "Reviews viewable by all" ON public.reviews;
DROP POLICY IF EXISTS "Clients can write reviews" ON public.reviews;
DROP POLICY IF EXISTS "Users can view own notifications" ON public.notifications;
DROP POLICY IF EXISTS "System/Users can insert notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can update own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can view own conversations" ON public.conversations;
DROP POLICY IF EXISTS "Users can create conversations" ON public.conversations;
DROP POLICY IF EXISTS "Users can update own conversations" ON public.conversations;
DROP POLICY IF EXISTS "Users can view messages in their conversations" ON public.messages;
DROP POLICY IF EXISTS "Users can insert messages" ON public.messages;
DROP POLICY IF EXISTS "Recipients can mark messages read" ON public.messages;
DROP POLICY IF EXISTS "Clients can manage favorites" ON public.favorites;
DROP POLICY IF EXISTS "Availability viewable by all" ON public.availability;
DROP POLICY IF EXISTS "Artisans can manage availability" ON public.availability;
DROP POLICY IF EXISTS "Portfolio viewable by all" ON public.portfolio;
DROP POLICY IF EXISTS "Artisans can manage portfolio" ON public.portfolio;
DROP POLICY IF EXISTS "Admins can view activity logs" ON public.activity_logs;
DROP POLICY IF EXISTS "Authenticated users can insert activity logs" ON public.activity_logs;
DROP POLICY IF EXISTS "Users can insert own reports" ON public.reports;
DROP POLICY IF EXISTS "Admins can view reports" ON public.reports;

-- Categories & Users
CREATE POLICY "Public categories are viewable by all" ON public.categories FOR SELECT USING (true);
CREATE POLICY "Admins can manage categories" ON public.categories FOR ALL USING (true) WITH CHECK (true);
DROP POLICY IF EXISTS "Approved artisans are viewable by all" ON public.artisans;
DROP POLICY IF EXISTS "Public user profiles are viewable by authenticated users" ON public.users;
DROP POLICY IF EXISTS "Users can manage own profile" ON public.users;
DROP POLICY IF EXISTS "Clients can view client profiles" ON public.clients;
DROP POLICY IF EXISTS "Clients can manage own profile" ON public.clients;
DROP POLICY IF EXISTS "Artisans can manage own profile" ON public.artisans;

-- Users, Clients & Artisans Policies
CREATE POLICY "Public user profiles viewable by all" ON public.users FOR SELECT USING (true);
CREATE POLICY "Users can insert profiles" ON public.users FOR INSERT WITH CHECK (true);
CREATE POLICY "Users can update profiles" ON public.users FOR UPDATE USING (true);

CREATE POLICY "Clients profiles viewable by all" ON public.clients FOR SELECT USING (true);
CREATE POLICY "Clients can insert profiles" ON public.clients FOR INSERT WITH CHECK (true);
CREATE POLICY "Clients can update profiles" ON public.clients FOR UPDATE USING (true);

CREATE POLICY "Artisans profiles viewable by all" ON public.artisans FOR SELECT USING (true);
CREATE POLICY "Artisans can insert profiles" ON public.artisans FOR INSERT WITH CHECK (true);
CREATE POLICY "Artisans can update profiles" ON public.artisans FOR UPDATE USING (true);

-- Bookings
CREATE POLICY "Users can view relevant bookings" ON public.bookings FOR SELECT USING (auth.uid() = client_id OR auth.uid() = artisan_id OR EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin'));
CREATE POLICY "Clients can create bookings" ON public.bookings FOR INSERT WITH CHECK (auth.uid() = client_id);
CREATE POLICY "Involved users can update bookings" ON public.bookings FOR UPDATE USING (auth.uid() = client_id OR auth.uid() = artisan_id);

-- Reviews
DROP POLICY IF EXISTS "Reviews viewable by all" ON public.reviews;
DROP POLICY IF EXISTS "Clients can write reviews" ON public.reviews;
DROP POLICY IF EXISTS "Users/Admins can manage reviews" ON public.reviews;

CREATE POLICY "Reviews viewable by all" ON public.reviews FOR SELECT USING (true);
CREATE POLICY "Clients can write reviews" ON public.reviews FOR INSERT WITH CHECK (true);
CREATE POLICY "Users/Admins can manage reviews" ON public.reviews FOR ALL USING (true) WITH CHECK (true);

-- Notifications
CREATE POLICY "Users can view own notifications" ON public.notifications FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "System/Users can insert notifications" ON public.notifications FOR INSERT WITH CHECK (true);
CREATE POLICY "Users can update own notifications" ON public.notifications FOR UPDATE USING (auth.uid() = user_id);

-- Conversations & Messages
CREATE POLICY "Users can view own conversations" ON public.conversations FOR SELECT USING (auth.uid() = client_id OR auth.uid() = artisan_id);
CREATE POLICY "Users can create conversations" ON public.conversations FOR INSERT WITH CHECK (auth.uid() = client_id OR auth.uid() = artisan_id);
CREATE POLICY "Users can update own conversations" ON public.conversations FOR UPDATE USING (auth.uid() = client_id OR auth.uid() = artisan_id);
CREATE POLICY "Users can view messages in their conversations" ON public.messages FOR SELECT USING (auth.uid() = sender_id OR auth.uid() = recipient_id);
CREATE POLICY "Users can insert messages" ON public.messages FOR INSERT WITH CHECK (auth.uid() = sender_id);
-- Both apps call markRead(), which flips `is_read` on messages addressed to
-- the current user. There was no UPDATE policy, so every one of those writes
-- was silently denied by RLS.
CREATE POLICY "Recipients can mark messages read" ON public.messages FOR UPDATE USING (auth.uid() = recipient_id) WITH CHECK (auth.uid() = recipient_id);

-- Favorites, Availability & Portfolio
CREATE POLICY "Clients can manage favorites" ON public.favorites FOR ALL USING (auth.uid() = client_id);
CREATE POLICY "Availability viewable by all" ON public.availability FOR SELECT USING (true);
CREATE POLICY "Artisans can manage availability" ON public.availability FOR ALL USING (auth.uid() = id);
CREATE POLICY "Portfolio viewable by all" ON public.portfolio FOR SELECT USING (true);
CREATE POLICY "Artisans can manage portfolio" ON public.portfolio FOR ALL USING (auth.uid() = artisan_id);

-- Activity Logs & Reports
-- These tables had RLS enabled with NO policies defined, which makes
-- Postgres deny every request by default. That silently failed every
-- admin moderation action (approve/reject/suspend artisan, suspend user,
-- dismiss report, etc.) because each one logs to activity_logs as its
-- last step — the status update itself succeeded, but the log insert
-- was rejected and the whole action reported back to the UI as "Failed".
-- It also blocked clients from being able to report a review.
CREATE POLICY "Admins can view activity logs" ON public.activity_logs FOR SELECT USING (EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin'));
CREATE POLICY "Authenticated users can insert activity logs" ON public.activity_logs FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can insert own reports" ON public.reports FOR INSERT WITH CHECK (auth.uid() = reporter_id);
CREATE POLICY "Admins can view reports" ON public.reports FOR SELECT USING (EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin'));

-- Complaints & Announcements (companion ArtisanLink app)
DROP POLICY IF EXISTS "Users can file complaints" ON public.complaints;
DROP POLICY IF EXISTS "Admins and reporters can view complaints" ON public.complaints;
DROP POLICY IF EXISTS "Admins can resolve complaints" ON public.complaints;
DROP POLICY IF EXISTS "Announcements readable by all" ON public.announcements;
DROP POLICY IF EXISTS "Admins can publish announcements" ON public.announcements;

CREATE POLICY "Users can file complaints" ON public.complaints FOR INSERT WITH CHECK (auth.uid() = reporter_id);
CREATE POLICY "Admins and reporters can view complaints" ON public.complaints FOR SELECT USING (auth.uid() = reporter_id OR EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin'));
CREATE POLICY "Admins can resolve complaints" ON public.complaints FOR UPDATE USING (EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin'));
-- Payments: only the two parties on the booking can see or act on them.
DROP POLICY IF EXISTS "Parties can view payments" ON public.payments;
DROP POLICY IF EXISTS "Clients can start payments" ON public.payments;
DROP POLICY IF EXISTS "Parties can update payments" ON public.payments;

CREATE POLICY "Parties can view payments" ON public.payments FOR SELECT USING (auth.uid() = client_id OR auth.uid() = artisan_id);
CREATE POLICY "Clients can start payments" ON public.payments FOR INSERT WITH CHECK (auth.uid() = client_id);
-- The artisan needs UPDATE so they can confirm a cash payment.
CREATE POLICY "Parties can update payments" ON public.payments FOR UPDATE USING (auth.uid() = client_id OR auth.uid() = artisan_id) WITH CHECK (auth.uid() = client_id OR auth.uid() = artisan_id);

CREATE POLICY "Announcements readable by all" ON public.announcements FOR SELECT USING (true);
CREATE POLICY "Admins can publish announcements" ON public.announcements FOR ALL USING (EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin')) WITH CHECK (EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin'));

-- =============================================================================
-- STORAGE BUCKETS SETUP (Public buckets for media uploads)
-- =============================================================================
INSERT INTO storage.buckets (id, name, public) VALUES
('profile_images', 'profile_images', true),
('portfolio', 'portfolio', true),
('booking_images', 'booking_images', true),
('review_photos', 'review_photos', true),
-- Chat attachments, uploaded by the companion ArtisanLink app.
('chat_images', 'chat_images', true)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Public storage view" ON storage.objects;
DROP POLICY IF EXISTS "Authenticated users can upload storage objects" ON storage.objects;
DROP POLICY IF EXISTS "Users can update own storage objects" ON storage.objects;
DROP POLICY IF EXISTS "Users can delete own storage objects" ON storage.objects;

CREATE POLICY "Public storage view" ON storage.objects FOR SELECT USING (true);
CREATE POLICY "Authenticated users can upload storage objects" ON storage.objects FOR INSERT WITH CHECK (auth.role() = 'authenticated');
CREATE POLICY "Users can update own storage objects" ON storage.objects FOR UPDATE USING (auth.uid() = owner);
CREATE POLICY "Users can delete own storage objects" ON storage.objects FOR DELETE USING (auth.uid() = owner);

-- =============================================================================
-- DATABASE TRIGGER FOR FCM PUSH NOTIFICATIONS
-- Automatically triggers Edge Function / Webhook when a row is inserted into public.notifications
-- =============================================================================
CREATE OR REPLACE FUNCTION public.trigger_fcm_push_notification()
RETURNS TRIGGER AS $$
BEGIN
    -- Perform an asynchronous HTTP POST via pg_net to the Supabase Edge Function
    -- Replace YOUR_PROJECT_REF with your Supabase Project Reference (e.g. xyzcompany)
    PERFORM net.http_post(
        url := 'https://YOUR_PROJECT_REF.supabase.co/functions/v1/push-notification',
        headers := jsonb_build_object('Content-Type', 'application/json'),
        body := jsonb_build_object(
            'record', row_to_json(NEW)
        )
    );
    RETURN NEW;
EXCEPTION WHEN OTHERS THEN
    -- Fallback: Do not block in-app notification insertion if webhook fails
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_notification_created ON public.notifications;
CREATE TRIGGER on_notification_created
    AFTER INSERT ON public.notifications
    FOR EACH ROW EXECUTE FUNCTION public.trigger_fcm_push_notification();

-- Enable Supabase Realtime for live updates
ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
ALTER PUBLICATION supabase_realtime ADD TABLE public.messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.conversations;
ALTER PUBLICATION supabase_realtime ADD TABLE public.bookings;
-- portfolio wasn't in the realtime publication, so newly added items never
-- reached the artisan's screen via the live stream (the app now also
-- updates its local list immediately on add/delete as a client-side
-- safety net, but this closes the gap for other listeners too).
ALTER PUBLICATION supabase_realtime ADD TABLE public.portfolio;

-- -----------------------------------------------------------------------------
-- PUSH DEVICES
-- One FCM token per app install. `users.fcm_token` holds a single value, but a
-- person can run ArtisanHub and ArtisanLink on the same phone, and the two are
-- separate Android packages with separate tokens — whichever app signed in last
-- would otherwise overwrite the other and silently stop receiving pushes.
-- `users.fcm_token` is still written for backwards compatibility.
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.user_devices (
    token TEXT PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    app TEXT NOT NULL DEFAULT 'artisanhub',   -- 'artisanhub' | 'artisanlink'
    platform TEXT NOT NULL DEFAULT 'android',
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_user_devices_user ON public.user_devices(user_id);

ALTER TABLE public.user_devices ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users manage their own devices" ON public.user_devices;
CREATE POLICY "Users manage their own devices" ON public.user_devices
    FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- -----------------------------------------------------------------------------
-- PUSH DELIVERY
-- Every notification either app creates lands in public.notifications, so one
-- trigger there covers both apps. It calls the `send-push` Edge Function, which
-- looks the user's device tokens up and forwards to FCM.
--
-- Requires the pg_net extension (Database -> Extensions -> enable "pg_net").
-- Replace <PROJECT_REF> and <SERVICE_ROLE_KEY> before running.
-- -----------------------------------------------------------------------------
CREATE EXTENSION IF NOT EXISTS pg_net;

CREATE OR REPLACE FUNCTION public.notify_push_on_notification()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    PERFORM net.http_post(
        url := 'https://<PROJECT_REF>.supabase.co/functions/v1/send-push',
        headers := jsonb_build_object(
            'Content-Type', 'application/json',
            'Authorization', 'Bearer <SERVICE_ROLE_KEY>'
        ),
        body := jsonb_build_object(
            'user_id', NEW.user_id,
            'title', NEW.title,
            'body', NEW.body,
            'type', NEW.type,
            'reference_id', NEW.reference_id,
            'data', COALESCE(NEW.data, '{}'::jsonb)
        )
    );
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_push ON public.notifications;
CREATE TRIGGER trg_notify_push
    AFTER INSERT ON public.notifications
    FOR EACH ROW EXECUTE FUNCTION public.notify_push_on_notification();

-- -----------------------------------------------------------------------------
-- NOTIFICATIONS INSERT POLICY (fix)
-- The policy live on the database only allowed a row where user_id = auth.uid(),
-- i.e. you could notify yourself and nobody else. Every "the other party gets
-- notified" path in both apps was therefore rejected by RLS — and because those
-- calls are deliberately best-effort, the failure was swallowed and never shown.
-- Notifications are addressed to the counterparty by design, so the INSERT check
-- has to allow it. Reading stays locked to the owner.
-- Dropped by lookup because the existing policy's name differs per environment.
-- -----------------------------------------------------------------------------
DO $$
DECLARE pol record;
BEGIN
    FOR pol IN
        SELECT policyname FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'notifications' AND cmd = 'INSERT'
    LOOP
        EXECUTE format('DROP POLICY %I ON public.notifications', pol.policyname);
    END LOOP;
END $$;

CREATE POLICY "Anyone signed in can create notifications"
    ON public.notifications FOR INSERT TO authenticated WITH CHECK (true);

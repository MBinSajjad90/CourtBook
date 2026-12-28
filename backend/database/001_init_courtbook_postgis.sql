-- ============================================================================
-- CourtBook v2.0 Complete PostgreSQL + PostGIS Database Schema (12 Tables)
-- Run directly in Supabase SQL Editor or PostgreSQL 16+ with PostGIS enabled.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. USERS (Players, Court Owners, Admins + Mandatory Owner Payout Account)
CREATE TABLE IF NOT EXISTS users (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  phone               VARCHAR(20) UNIQUE NOT NULL,           -- +923001234567 (OTP verified)
  full_name           VARCHAR(100) NOT NULL DEFAULT '',
  role                VARCHAR(20) NOT NULL DEFAULT 'player', -- player | owner | admin
  city                VARCHAR(60),
  payout_type         VARCHAR(20),                           -- jazzcash | easypaisa | bank | raast
  payout_account_no   VARCHAR(40),                           -- Mandatory for court owners
  payout_title        VARCHAR(100),
  payout_otp_verified BOOLEAN NOT NULL DEFAULT FALSE,        -- Verified by OTP
  payout_admin_status VARCHAR(20) NOT NULL DEFAULT 'pending',-- pending | verified | rejected
  is_suspended        BOOLEAN NOT NULL DEFAULT FALSE,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. USER_SESSIONS (1 Owner ID -> Multiple Mobile Phones: Owner at Home + Manager at Site)
CREATE TABLE IF NOT EXISTS user_sessions (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  device_label    VARCHAR(80) NOT NULL DEFAULT 'Mobile Device',
  device_model    VARCHAR(80),
  refresh_hash    TEXT NOT NULL,
  fcm_token       TEXT,                                      -- Push alerts sent to ALL active devices
  last_active_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  is_revoked      BOOLEAN NOT NULL DEFAULT FALSE,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_sessions_user ON user_sessions (user_id, is_revoked);

-- 3. VENUES (Mandatory + Optional Infrastructure, Load-Shedding, Generator & Pin Guard)
CREATE TABLE IF NOT EXISTS venues (
  id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name                 VARCHAR(140) NOT NULL,
  owner_name           VARCHAR(100) NOT NULL,                -- Mandatory
  manager_name         VARCHAR(100),                         -- Optional
  manager_phone        VARCHAR(20),                          -- Optional
  contact_phone        VARCHAR(20) NOT NULL,
  whatsapp_phone       VARCHAR(20),
  address_text         TEXT NOT NULL,
  area_name            VARCHAR(100) NOT NULL,
  city                 VARCHAR(60) NOT NULL,
  location             GEOGRAPHY(Point, 4326) NOT NULL,      -- Venue GPS pin (lng, lat)
  creator_gps          GEOGRAPHY(Point, 4326),               -- Registration device GPS
  pin_mismatch_flag    BOOLEAN NOT NULL DEFAULT FALSE,       -- True if >500m mismatch
  no_of_courts         SMALLINT NOT NULL DEFAULT 1,          -- Mandatory
  base_hourly_pkr      INTEGER NOT NULL,                     -- Mandatory
  court_length_ft      NUMERIC(6,2),                         -- Optional
  court_width_ft       NUMERIC(6,2),                         -- Optional
  court_height_ft      NUMERIC(6,2),                         -- Optional
  has_floodlights      BOOLEAN NOT NULL DEFAULT FALSE,       -- Optional
  has_ups              BOOLEAN NOT NULL DEFAULT FALSE,       -- Optional
  loadshedding_hours   VARCHAR(60),                          -- Optional e.g. '2 hrs (4-6 PM)'
  has_generator        BOOLEAN NOT NULL DEFAULT FALSE,       -- Optional
  generator_hourly_pkr INTEGER,                              -- Extra generator rate/hr
  has_camera           BOOLEAN NOT NULL DEFAULT FALSE,       -- Optional CCTV / match cam
  amenities            JSONB NOT NULL DEFAULT '{}'::jsonb,   -- parking, water, washrooms
  status               VARCHAR(20) NOT NULL DEFAULT 'pending', -- pending | approved | suspended
  is_featured          BOOLEAN NOT NULL DEFAULT FALSE,
  created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_venues_location ON venues USING GIST (location);
CREATE INDEX IF NOT EXISTS idx_venues_status_city ON venues (status, city);

-- 4. VENUE_SPORTS (Mandatory Surface/Pitch Type + Sport-Specific Gear JSONB)
CREATE TABLE IF NOT EXISTS venue_sports (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  venue_id        UUID NOT NULL REFERENCES venues(id) ON DELETE CASCADE,
  sport_type      VARCHAR(30) NOT NULL,                      -- indoor_cricket | outdoor_cricket | badminton | basketball | futsal | padel
  surface_type    VARCHAR(40) NOT NULL,                      -- mat | cement | mud | wooden | astroturf | acrylic | grass
  court_count     SMALLINT NOT NULL DEFAULT 1,
  hourly_pkr      INTEGER,
  sport_specs     JSONB NOT NULL DEFAULT '{}'::jsonb         -- {"bats":4,"balls":6,"tapes":3}
);

-- 5. VENUE_PHOTOS
CREATE TABLE IF NOT EXISTS venue_photos (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  venue_id        UUID NOT NULL REFERENCES venues(id) ON DELETE CASCADE,
  image_url       TEXT NOT NULL,
  sort_order      SMALLINT NOT NULL DEFAULT 0
);

-- 6. VENUE_SLOTS (Live 1-Tap Free / Booked / Deal / Blocked Hourly Slots)
CREATE TABLE IF NOT EXISTS venue_slots (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  venue_id        UUID NOT NULL REFERENCES venues(id) ON DELETE CASCADE,
  sport_type      VARCHAR(30) NOT NULL,
  slot_date       DATE NOT NULL,
  start_time      TIME NOT NULL,
  end_time        TIME NOT NULL,
  status          VARCHAR(20) NOT NULL DEFAULT 'free',       -- free | booked | deal | blocked
  price_pkr       INTEGER NOT NULL,
  discount_pct    SMALLINT NOT NULL DEFAULT 0,
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (venue_id, sport_type, slot_date, start_time)
);
CREATE INDEX IF NOT EXISTS idx_slots_lookup ON venue_slots (venue_id, slot_date, status);

-- 7. CHAT_THREADS & 8. CHAT_MESSAGES (Real-time Player <-> Owner/Manager)
CREATE TABLE IF NOT EXISTS chat_threads (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  venue_id        UUID NOT NULL REFERENCES venues(id) ON DELETE CASCADE,
  player_id       UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  owner_id        UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  last_message_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (venue_id, player_id)
);

CREATE TABLE IF NOT EXISTS chat_messages (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  thread_id       UUID NOT NULL REFERENCES chat_threads(id) ON DELETE CASCADE,
  sender_id       UUID NOT NULL REFERENCES users(id),
  body            TEXT NOT NULL,
  is_read         BOOLEAN NOT NULL DEFAULT FALSE,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_messages_thread ON chat_messages (thread_id, created_at);

-- 9. FEE_PAYMENTS ('Pay Fee' Button Ledger to Verified Owner Payout Account)
CREATE TABLE IF NOT EXISTS fee_payments (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  venue_id        UUID NOT NULL REFERENCES venues(id),
  slot_id         UUID REFERENCES venue_slots(id),
  player_id       UUID NOT NULL REFERENCES users(id),
  amount_pkr      INTEGER NOT NULL,
  method          VARCHAR(30) NOT NULL,                      -- jazzcash | easypaisa | raast | bank
  txn_ref         VARCHAR(80),
  proof_img_url   TEXT,
  status          VARCHAR(20) NOT NULL DEFAULT 'submitted',  -- submitted | confirmed | disputed
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 10. LEAD_EVENTS (Owner Insights: Views, Get Number, WhatsApp, Location, Chat, Pay Fee)
CREATE TABLE IF NOT EXISTS lead_events (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  venue_id        UUID NOT NULL REFERENCES venues(id) ON DELETE CASCADE,
  user_id         UUID REFERENCES users(id) ON DELETE SET NULL,
  event_type      VARCHAR(30) NOT NULL,                      -- view | get_number | whatsapp | location | chat | pay_fee
  distance_meters INTEGER,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_leads_venue_date ON lead_events (venue_id, created_at);

-- 11. BANNER_PROMOTIONS (Optional Paid Home Screen Main Banner Rent)
CREATE TABLE IF NOT EXISTS banner_promotions (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  venue_id        UUID NOT NULL REFERENCES venues(id) ON DELETE CASCADE,
  owner_id        UUID NOT NULL REFERENCES users(id),
  plan_type       VARCHAR(20) NOT NULL,                      -- weekly | monthly | custom
  amount_pkr      INTEGER NOT NULL,
  banner_img_url  TEXT NOT NULL,
  city            VARCHAR(60) NOT NULL,
  payment_method  VARCHAR(30),
  payment_proof   TEXT,
  status          VARCHAR(20) NOT NULL DEFAULT 'pending',    -- pending | active | expired | rejected
  starts_at       TIMESTAMPTZ,
  ends_at         TIMESTAMPTZ,
  impressions     INTEGER NOT NULL DEFAULT 0,
  clicks          INTEGER NOT NULL DEFAULT 0,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 12. SPORTS_LAWS (Synced Offline to Flutter App)
CREATE TABLE IF NOT EXISTS sports_laws (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sport_type      VARCHAR(30) NOT NULL,                      -- cricket | indoor_cricket | badminton | basketball
  section_title   VARCHAR(120) NOT NULL,
  rule_title      VARCHAR(150) NOT NULL,
  summary_en      TEXT NOT NULL,
  summary_ur      TEXT,
  keywords        TEXT[] NOT NULL DEFAULT '{}',
  version         INTEGER NOT NULL DEFAULT 1,
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

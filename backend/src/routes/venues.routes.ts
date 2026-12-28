import { Router } from 'express';
import { z } from 'zod';
import { db } from '../db/pg';

export const venuesRouter = Router();
export const publicRouter = Router();

/**
 * GET /api/v1/venues/nearby?lat=31.55&lng=74.29&radius_km=3&sport=indoor_cricket&free_today=true
 * Runs real PostGIS ST_DWithin + ST_Distance on Supabase!
 */
venuesRouter.get('/nearby', async (req, res) => {
  const lat = Number(req.query.lat);
  const lng = Number(req.query.lng);
  const radiusKm = Number(req.query.radius_km ?? 3);
  const sport = typeof req.query.sport === 'string' && req.query.sport !== 'all' ? req.query.sport : null;
  const freeTodayOnly = req.query.free_today === 'true';

  if (Number.isNaN(lat) || Number.isNaN(lng)) {
    return res.status(400).json({ error: 'Mandatory GPS coordinates (lat, lng) are required' });
  }

  try {
    const radiusMeters = Math.max(500, Math.round(radiusKm * 1000));
    const { rows } = await db().query(
      `SELECT
         v.id,
         v.owner_id AS "ownerId",
         v.name,
         v.owner_name AS "ownerName",
         v.manager_name AS "managerName",
         v.manager_phone AS "managerPhone",
         v.contact_phone AS "contactPhone",
         v.whatsapp_phone AS "whatsappPhone",
         v.address_text AS "addressText",
         v.area_name AS "areaName",
         v.city,
         ST_Y(v.location::geometry) AS lat,
         ST_X(v.location::geometry) AS lng,
         v.no_of_courts AS "noOfCourts",
         v.base_hourly_pkr AS "baseHourlyPkr",
         v.court_length_ft AS "courtLengthFt",
         v.court_width_ft AS "courtWidthFt",
         v.court_height_ft AS "courtHeightFt",
         v.has_floodlights AS "hasFloodlights",
         v.has_ups AS "hasUps",
         v.loadshedding_hours AS "loadsheddingHours",
         v.has_generator AS "hasGenerator",
         v.generator_hourly_pkr AS "generatorHourlyPkr",
         v.has_camera AS "hasCamera",
         v.amenities,
         v.is_featured AS "isFeatured",
         COALESCE(vs.sport_type, 'indoor_cricket') AS "sportType",
         COALESCE(vs.surface_type, 'mat') AS "surfaceType",
         COALESCE(vs.sport_specs, '{}'::jsonb) AS "sportSpecs",
         ROUND(ST_Distance(v.location, ST_SetSRID(ST_MakePoint($1, $2), 4326)::geography))::int AS "distanceMeters",
         ROUND((ST_Distance(v.location, ST_SetSRID(ST_MakePoint($1, $2), 4326)::geography) / 1000.0)::numeric, 2)::float AS "distanceKm",
         (ST_Distance(v.location, ST_SetSRID(ST_MakePoint($1, $2), 4326)::geography) <= 3000) AS "notFar",
         COUNT(s.id) FILTER (WHERE s.status IN ('free', 'deal') AND s.slot_date = CURRENT_DATE)::int AS "freeSlotsToday"
       FROM venues v
       LEFT JOIN venue_sports vs ON vs.venue_id = v.id
       LEFT JOIN venue_slots s ON s.venue_id = v.id
       WHERE v.status = 'approved'
         AND ST_DWithin(v.location, ST_SetSRID(ST_MakePoint($1, $2), 4326)::geography, $3)
         AND ($4::text IS NULL OR vs.sport_type = $4)
       GROUP BY v.id, vs.sport_type, vs.surface_type, vs.sport_specs
       HAVING ($5::boolean = false OR COUNT(s.id) FILTER (WHERE s.status IN ('free', 'deal') AND s.slot_date = CURRENT_DATE) > 0)
       ORDER BY v.is_featured DESC, "distanceMeters" ASC`,
      [lng, lat, radiusMeters, sport, freeTodayOnly],
    );

    return res.json({ radiusKm, count: rows.length, venues: rows });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** GET /api/v1/venues/:id — Live venue details, verified payout info & slots */
venuesRouter.get('/:id', async (req, res) => {
  try {
    const venueRes = await db().query(
      `SELECT v.*,
              ST_Y(v.location::geometry) AS lat,
              ST_X(v.location::geometry) AS lng,
              u.payout_type, u.payout_account_no, u.payout_title,
              u.payout_otp_verified, u.payout_admin_status
       FROM venues v
       JOIN users u ON u.id = v.owner_id
       WHERE v.id = $1`,
      [req.params.id],
    );
    if (venueRes.rows.length === 0) return res.status(404).json({ error: 'Venue not found' });
    const row = venueRes.rows[0];

    const slotsRes = await db().query(
      `SELECT id, venue_id AS "venueId", sport_type AS "sportType",
              slot_date AS "slotDate", start_time AS "startTime", end_time AS "endTime",
              status, price_pkr AS "pricePkr", discount_pct AS "discountPct"
       FROM venue_slots
       WHERE venue_id = $1 AND slot_date >= CURRENT_DATE
       ORDER BY slot_date ASC, start_time ASC`,
      [req.params.id],
    );

    return res.json({
      venue: row,
      payout: row.payout_otp_verified
        ? {
            payoutType: row.payout_type,
            payoutAccountNo: row.payout_account_no,
            payoutTitle: row.payout_title,
            verified: row.payout_admin_status === 'verified',
          }
        : null,
      slots: slotsRes.rows,
    });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

const leadSchema = z.object({
  eventType: z.enum(['view', 'get_number', 'whatsapp', 'location', 'chat', 'pay_fee']),
  userId: z.string().uuid().optional(),
  distanceMeters: z.number().int().optional(),
});

/** POST /api/v1/venues/:id/lead — Persists lead ROI event to Supabase `lead_events` */
venuesRouter.post('/:id/lead', async (req, res) => {
  const parsed = leadSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  try {
    const venueRes = await db().query(
      `SELECT id, owner_name, contact_phone, whatsapp_phone, manager_name, manager_phone,
              address_text, ST_Y(location::geometry) AS lat, ST_X(location::geometry) AS lng
       FROM venues WHERE id = $1`,
      [req.params.id],
    );
    if (venueRes.rows.length === 0) return res.status(404).json({ error: 'Venue not found' });
    const v = venueRes.rows[0];

    const leadRes = await db().query(
      `INSERT INTO lead_events (venue_id, user_id, event_type, distance_meters)
       VALUES ($1, $2, $3, $4)
       RETURNING id`,
      [v.id, parsed.data.userId || null, parsed.data.eventType, parsed.data.distanceMeters || null],
    );

    return res.status(201).json({
      logged: true,
      leadId: leadRes.rows[0].id,
      contact: {
        ownerName: v.owner_name,
        contactPhone: v.contact_phone,
        whatsappPhone: v.whatsapp_phone,
        managerName: v.manager_name,
        managerPhone: v.manager_phone,
      },
      location: { lat: v.lat, lng: v.lng, addressText: v.address_text },
    });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** GET /api/v1/banners/active?city=Lahore */
publicRouter.get('/banners/active', async (req, res) => {
  const city = typeof req.query.city === 'string' ? req.query.city : null;
  try {
    const { rows } = await db().query(
      `SELECT b.id, b.venue_id AS "venueId", v.name AS "venueName",
              b.plan_type AS "planType", b.amount_pkr AS "amountPkr",
              b.banner_img_url AS "bannerImgUrl", b.city, b.status,
              b.impressions, b.clicks, b.starts_at AS "startsAt", b.ends_at AS "endsAt"
       FROM banner_promotions b
       JOIN venues v ON v.id = b.venue_id
       WHERE b.status = 'active'
         AND ($1::text IS NULL OR LOWER(b.city) = LOWER($1))
       ORDER BY b.created_at DESC`,
      [city],
    );
    return res.json({ count: rows.length, banners: rows });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** GET /api/v1/laws — Live Sports Laws from Supabase */
publicRouter.get('/laws', async (req, res) => {
  const sport = typeof req.query.sport === 'string' ? req.query.sport : null;
  try {
    const { rows } = await db().query(
      `SELECT id, sport_type AS "sportType", section_title AS "sectionTitle",
              rule_title AS "ruleTitle", summary_en AS "summaryEn",
              summary_ur AS "summaryUr", keywords, version
       FROM sports_laws
       WHERE ($1::text IS NULL OR sport_type = $1)
       ORDER BY sport_type ASC, rule_title ASC`,
      [sport],
    );
    return res.json({ version: 1, count: rows.length, laws: rows });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

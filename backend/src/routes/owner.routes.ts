import { Router } from 'express';
import { z } from 'zod';
import { db } from '../db/pg';
import { requireAuth, requireRole } from '../middleware/auth';

export const ownerRouter = Router();
ownerRouter.use(requireAuth, requireRole('owner', 'admin'));

/** GET /api/v1/owner/venues — Returns only the logged-in owner's venues (pending, approved, suspended) */
ownerRouter.get('/venues', async (req, res) => {
  try {
    const { rows } = await db().query(
      `SELECT v.id, v.name, v.owner_name AS "ownerName", v.manager_name AS "managerName",
              v.manager_phone AS "managerPhone", v.contact_phone AS "contactPhone",
              v.whatsapp_phone AS "whatsappPhone", v.address_text AS "addressText",
              v.area_name AS "areaName", v.city, v.no_of_courts AS "noOfCourts",
              v.base_hourly_pkr AS "baseHourlyPkr", v.has_floodlights AS "hasFloodlights",
              v.has_ups AS "hasUps", v.loadshedding_hours AS "loadsheddingHours",
              v.has_generator AS "hasGenerator", v.generator_hourly_pkr AS "generatorHourlyPkr",
              v.has_camera AS "hasCamera", v.status, v.pin_mismatch_flag AS "pinMismatchFlag",
              ST_Y(v.location::geometry) AS lat, ST_X(v.location::geometry) AS lng,
              COALESCE(vs.sport_type, 'indoor_cricket') AS "sportType",
              COALESCE(vs.surface_type, 'mat') AS "surfaceType",
              COALESCE(vs.sport_specs, '{}'::jsonb) AS "sportSpecs"
       FROM venues v
       LEFT JOIN venue_sports vs ON vs.venue_id = v.id
       WHERE v.owner_id = $1
       ORDER BY v.created_at DESC`,
      [req.auth!.userId],
    );
    return res.json({ count: rows.length, venues: rows });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

const createVenueSchema = z.object({
  name: z.string().min(2).max(140),
  ownerName: z.string().min(2).max(100),
  contactPhone: z.string().min(10).max(20),
  addressText: z.string().min(4),
  areaName: z.string().min(2),
  city: z.string().min(2),
  lat: z.number(),
  lng: z.number(),
  noOfCourts: z.number().int().min(1),
  baseHourlyPkr: z.number().int().min(100),
  sportType: z.string().min(2),
  surfaceType: z.string().min(2),
  managerName: z.string().optional(),
  managerPhone: z.string().optional(),
  whatsappPhone: z.string().optional(),
  creatorLat: z.number().optional(),
  creatorLng: z.number().optional(),
  courtLengthFt: z.number().optional(),
  courtWidthFt: z.number().optional(),
  courtHeightFt: z.number().optional(),
  hasFloodlights: z.boolean().default(false),
  hasUps: z.boolean().default(false),
  loadsheddingHours: z.string().optional(),
  hasGenerator: z.boolean().default(false),
  generatorHourlyPkr: z.number().int().optional(),
  hasCamera: z.boolean().default(false),
  sportSpecs: z.record(z.union([z.string(), z.number(), z.boolean()])).default({}),
  amenities: z.record(z.boolean()).default({}),
  photos: z.array(z.string()).default([]),
});

/**
 * POST /api/v1/owner/venues
 * Persists Venue (PostGIS point + >500m pin mismatch check), VenueSport, and auto-generates today's slots!
 */
ownerRouter.post('/venues', async (req, res) => {
  const parsed = createVenueSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  try {
    const ownerRes = await db().query(`SELECT payout_otp_verified FROM users WHERE id = $1`, [
      req.auth!.userId,
    ]);
    if (!ownerRes.rows[0]?.payout_otp_verified) {
      return res.status(400).json({
        error: 'Please add and OTP-verify your Payout Account Number before registering a venue.',
      });
    }

    const d = parsed.data;
    const creatorLng = d.creatorLng ?? d.lng;
    const creatorLat = d.creatorLat ?? d.lat;

    const venueRes = await db().query(
      `INSERT INTO venues (
         owner_id, name, owner_name, manager_name, manager_phone, contact_phone, whatsapp_phone,
         address_text, area_name, city, location, creator_gps, pin_mismatch_flag,
         no_of_courts, base_hourly_pkr, court_length_ft, court_width_ft, court_height_ft,
         has_floodlights, has_ups, loadshedding_hours, has_generator, generator_hourly_pkr,
         has_camera, amenities, status
       ) VALUES (
         $1, $2, $3, $4, $5, $6, $7,
         $8, $9, $10,
         ST_SetSRID(ST_MakePoint($11, $12), 4326)::geography,
         ST_SetSRID(ST_MakePoint($13, $14), 4326)::geography,
         ST_Distance(
           ST_SetSRID(ST_MakePoint($11, $12), 4326)::geography,
           ST_SetSRID(ST_MakePoint($13, $14), 4326)::geography
         ) > 500,
         $15, $16, $17, $18, $19,
         $20, $21, $22, $23, $24,
         $25, $26::jsonb, 'pending'
       )
       RETURNING id, name, pin_mismatch_flag AS "pinMismatchFlag", status, created_at AS "createdAt"`,
      [
        req.auth!.userId,
        d.name,
        d.ownerName,
        d.managerName || null,
        d.managerPhone || null,
        d.contactPhone,
        d.whatsappPhone || d.contactPhone,
        d.addressText,
        d.areaName,
        d.city,
        d.lng,
        d.lat,
        creatorLng,
        creatorLat,
        d.noOfCourts,
        d.baseHourlyPkr,
        d.courtLengthFt ?? null,
        d.courtWidthFt ?? null,
        d.courtHeightFt ?? null,
        d.hasFloodlights,
        d.hasUps,
        d.loadsheddingHours || null,
        d.hasGenerator,
        d.generatorHourlyPkr ?? null,
        d.hasCamera,
        JSON.stringify(d.amenities),
      ],
    );
    const venue = venueRes.rows[0];

    await db().query(
      `INSERT INTO venue_sports (venue_id, sport_type, surface_type, court_count, hourly_pkr, sport_specs)
       VALUES ($1, $2, $3, $4, $5, $6::jsonb)`,
      [venue.id, d.sportType, d.surfaceType, d.noOfCourts, d.baseHourlyPkr, JSON.stringify(d.sportSpecs)],
    );

    // Auto-create today's evening/night hourly slots (5 PM -> 11 PM) so 1-tap manager works immediately
    for (let hour = 17; hour <= 23; hour++) {
      const start = `${String(hour).padStart(2, '0')}:00`;
      const end = `${String((hour + 1) % 24).padStart(2, '0')}:00`;
      await db().query(
        `INSERT INTO venue_slots (venue_id, sport_type, slot_date, start_time, end_time, status, price_pkr)
         VALUES ($1, $2, CURRENT_DATE, $3, $4, 'free', $5)
         ON CONFLICT DO NOTHING`,
        [venue.id, d.sportType, start, end, d.baseHourlyPkr],
      );
    }

    return res.status(201).json({
      message: 'Venue saved in Supabase for Web Admin approval (100% Free Listing)',
      pinMismatchFlag: venue.pinMismatchFlag,
      venue,
    });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

const toggleSlotSchema = z.object({
  slotId: z.string().uuid(),
  status: z.enum(['free', 'booked', 'deal', 'blocked']),
  discountPct: z.number().int().min(0).max(80).optional(),
});

/** PATCH /api/v1/owner/slots/toggle — Live 1-Tap Slot Update in Supabase */
ownerRouter.patch('/slots/toggle', async (req, res) => {
  const parsed = toggleSlotSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  try {
    const slotRes = await db().query(
      `SELECT s.id, v.owner_id FROM venue_slots s JOIN venues v ON v.id = s.venue_id WHERE s.id = $1`,
      [parsed.data.slotId],
    );
    if (slotRes.rows.length === 0) return res.status(404).json({ error: 'Slot not found' });
    if (slotRes.rows[0].owner_id !== req.auth!.userId && req.auth!.role !== 'admin') {
      return res.status(403).json({ error: 'Not authorized for this venue' });
    }

    const updated = await db().query(
      `UPDATE venue_slots
       SET status = $1, discount_pct = COALESCE($2, discount_pct), updated_at = NOW()
       WHERE id = $3
       RETURNING id, venue_id AS "venueId", start_time AS "startTime", end_time AS "endTime",
                 status, price_pkr AS "pricePkr", discount_pct AS "discountPct"`,
      [parsed.data.status, parsed.data.discountPct ?? null, parsed.data.slotId],
    );

    return res.json({ message: 'Slot updated live in Supabase', slot: updated.rows[0] });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** GET /api/v1/owner/venues/:id/analytics — Real aggregated insights from Supabase */
ownerRouter.get('/venues/:id/analytics', async (req, res) => {
  try {
    const vRes = await db().query(`SELECT id, name, owner_id FROM venues WHERE id = $1`, [req.params.id]);
    if (vRes.rows.length === 0) return res.status(404).json({ error: 'Venue not found' });
    if (vRes.rows[0].owner_id !== req.auth!.userId && req.auth!.role !== 'admin') {
      return res.status(403).json({ error: 'Not authorized' });
    }

    const leadRes = await db().query(
      `SELECT
         COUNT(*) FILTER (WHERE event_type = 'view')::int AS views,
         COUNT(*) FILTER (WHERE event_type = 'get_number')::int AS "getNumberTaps",
         COUNT(*) FILTER (WHERE event_type = 'whatsapp')::int AS "whatsappTaps",
         COUNT(*) FILTER (WHERE event_type = 'location')::int AS "getLocationTaps",
         COUNT(*) FILTER (WHERE event_type = 'chat')::int AS "chatOpens"
       FROM lead_events WHERE venue_id = $1`,
      [req.params.id],
    );
    const feeRes = await db().query(
      `SELECT COUNT(*)::int AS "feeSubmissions",
              COALESCE(SUM(amount_pkr) FILTER (WHERE status = 'confirmed'), 0)::int AS "confirmedFeesPkr"
       FROM fee_payments WHERE venue_id = $1`,
      [req.params.id],
    );

    return res.json({
      venueId: vRes.rows[0].id,
      venueName: vRes.rows[0].name,
      metrics: { ...leadRes.rows[0], ...feeRes.rows[0] },
    });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

const bannerRentSchema = z.object({
  venueId: z.string().uuid(),
  planType: z.enum(['weekly', 'monthly', 'custom']),
  amountPkr: z.number().int().min(1000),
  bannerImgUrl: z.string().url(),
  paymentMethod: z.enum(['jazzcash', 'easypaisa', 'bank', 'raast']),
  paymentProof: z.string().min(3),
});

/** POST /api/v1/owner/banners — Optional Paid Home Screen Main Banner Rent */
ownerRouter.post('/banners', async (req, res) => {
  const parsed = bannerRentSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  try {
    const vRes = await db().query(`SELECT id, city, owner_id FROM venues WHERE id = $1`, [
      parsed.data.venueId,
    ]);
    if (vRes.rows.length === 0 || vRes.rows[0].owner_id !== req.auth!.userId) {
      return res.status(404).json({ error: 'Venue not found for this owner' });
    }

    const bRes = await db().query(
      `INSERT INTO banner_promotions (venue_id, owner_id, plan_type, amount_pkr, banner_img_url, city, payment_method, payment_proof, status)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, 'pending')
       RETURNING *`,
      [
        parsed.data.venueId,
        req.auth!.userId,
        parsed.data.planType,
        parsed.data.amountPkr,
        parsed.data.bannerImgUrl,
        vRes.rows[0].city,
        parsed.data.paymentMethod,
        parsed.data.paymentProof,
      ],
    );
    return res.status(201).json({ message: 'Home Banner rent submitted for Admin approval', banner: bRes.rows[0] });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

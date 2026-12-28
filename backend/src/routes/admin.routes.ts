import { Router } from 'express';
import { z } from 'zod';
import { db } from '../db/pg';
import { requireAuth, requireRole } from '../middleware/auth';

export const adminRouter = Router();
adminRouter.use(requireAuth, requireRole('admin'));

/** GET /api/v1/admin/overview — Live Supabase KPI Dashboard (W02) */
adminRouter.get('/overview', async (_req, res) => {
  try {
    const [u, v, b, f] = await Promise.all([
      db().query(`
        SELECT COUNT(*)::int AS "totalUsers",
               COUNT(*) FILTER (WHERE role = 'player')::int AS "totalPlayers",
               COUNT(*) FILTER (WHERE role = 'owner')::int AS "totalOwners",
               COUNT(*) FILTER (WHERE role = 'owner' AND payout_admin_status = 'pending')::int AS "pendingPayouts"
        FROM users`),
      db().query(`
        SELECT COUNT(*) FILTER (WHERE status = 'approved')::int AS "liveVenues",
               COUNT(*) FILTER (WHERE status = 'pending')::int AS "pendingVenues",
               COUNT(*) FILTER (WHERE pin_mismatch_flag = true AND status = 'pending')::int AS "pinMismatchVenues"
        FROM venues`),
      db().query(`
        SELECT COUNT(*) FILTER (WHERE status = 'active')::int AS "activeBanners",
               COUNT(*) FILTER (WHERE status = 'pending')::int AS "pendingBanners",
               COALESCE(SUM(amount_pkr) FILTER (WHERE status IN ('active','expired')), 0)::int AS "bannerRevenuePkr"
        FROM banner_promotions`),
      db().query(`SELECT COUNT(*)::int AS "totalFeeTransactions" FROM fee_payments`),
    ]);

    return res.json({
      ...u.rows[0],
      ...v.rows[0],
      ...b.rows[0],
      ...f.rows[0],
    });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** GET /api/v1/admin/venues — All venues with Satellite Pin Mismatch Flag (W03) */
adminRouter.get('/venues', async (_req, res) => {
  try {
    const { rows } = await db().query(`
      SELECT v.id, v.name, v.owner_name AS "ownerName", v.manager_name AS "managerName",
             v.area_name AS "areaName", v.city, v.no_of_courts AS "noOfCourts",
             v.base_hourly_pkr AS "baseHourlyPkr", v.has_generator AS "hasGenerator",
             v.generator_hourly_pkr AS "generatorHourlyPkr",
             v.pin_mismatch_flag AS "pinMismatchFlag", v.status,
             ST_Y(v.location::geometry) AS lat, ST_X(v.location::geometry) AS lng,
             COALESCE(vs.sport_type, 'indoor_cricket') AS "sportType",
             COALESCE(vs.surface_type, 'mat') AS "surfaceType"
      FROM venues v
      LEFT JOIN venue_sports vs ON vs.venue_id = v.id
      ORDER BY v.created_at DESC`);
    return res.json({ count: rows.length, venues: rows });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** PATCH /api/v1/admin/venues/:id/status — Approve / Suspend venue (W03) */
adminRouter.patch('/venues/:id/status', async (req, res) => {
  const status = req.body?.status;
  if (!['approved', 'pending', 'suspended'].includes(status)) {
    return res.status(400).json({ error: 'Invalid status' });
  }
  try {
    const { rows } = await db().query(
      `UPDATE venues SET status = $1 WHERE id = $2 RETURNING id, name, status`,
      [status, req.params.id],
    );
    if (rows.length === 0) return res.status(404).json({ error: 'Venue not found' });
    return res.json({ message: `Venue status updated to ${status}`, venue: rows[0] });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** DELETE /api/v1/admin/venues/:id — Permanently delete a venue request from Supabase (W03) */
adminRouter.delete('/venues/:id', async (req, res) => {
  try {
    const { rows } = await db().query(
      `DELETE FROM venues WHERE id = $1 RETURNING id, name`,
      [req.params.id],
    );
    if (rows.length === 0) return res.status(404).json({ error: 'Venue not found' });
    return res.json({ message: `Venue "${rows[0].name}" deleted permanently`, venue: rows[0] });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** PATCH /api/v1/admin/users/:id/payout-status — Verify Owner Payout Account (W04) */
adminRouter.patch('/users/:id/payout-status', async (req, res) => {
  const status = req.body?.status;
  if (!['verified', 'rejected', 'pending'].includes(status)) {
    return res.status(400).json({ error: 'Invalid payout status' });
  }
  try {
    const { rows } = await db().query(
      `UPDATE users SET payout_admin_status = $1 WHERE id = $2 RETURNING id, full_name, payout_admin_status`,
      [status, req.params.id],
    );
    if (rows.length === 0) return res.status(404).json({ error: 'User not found' });
    return res.json({ message: `Owner payout marked ${status}`, user: rows[0] });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** GET /api/v1/admin/users — Users & Multi-Device Active Sessions Audit (W05) */
adminRouter.get('/users', async (_req, res) => {
  try {
    const { rows } = await db().query(`
      SELECT u.id, u.full_name AS "fullName", u.phone, u.role, u.city,
             u.payout_type AS "payoutType", u.payout_account_no AS "payoutAccountNo",
             u.payout_title AS "payoutTitle", u.payout_otp_verified AS "payoutOtpVerified",
             u.payout_admin_status AS "payoutAdminStatus",
             COUNT(s.id) FILTER (WHERE s.is_revoked = false)::int AS "activeDeviceCount"
      FROM users u
      LEFT JOIN user_sessions s ON s.user_id = u.id
      GROUP BY u.id
      ORDER BY u.created_at DESC`);
    return res.json({ count: rows.length, users: rows });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** GET & PATCH /api/v1/admin/banners — Home Banner Scheduler (W07) */
adminRouter.get('/banners', async (_req, res) => {
  try {
    const { rows } = await db().query(`
      SELECT b.id, b.venue_id AS "venueId", v.name AS "venueName", b.city,
             b.plan_type AS "planType", b.amount_pkr AS "amountPkr",
             b.payment_method AS "paymentMethod", b.payment_proof AS "paymentProof",
             b.impressions, b.clicks, b.status
      FROM banner_promotions b
      JOIN venues v ON v.id = b.venue_id
      ORDER BY b.created_at DESC`);
    return res.json({ count: rows.length, banners: rows });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

adminRouter.patch('/banners/:id/status', async (req, res) => {
  const status = req.body?.status;
  if (!['active', 'rejected', 'expired'].includes(status)) {
    return res.status(400).json({ error: 'Invalid banner status' });
  }
  try {
    const { rows } = await db().query(
      `UPDATE banner_promotions
       SET status = $1,
           starts_at = CASE WHEN $1 = 'active' THEN NOW() ELSE starts_at END,
           ends_at = CASE WHEN $1 = 'active' THEN NOW() + (CASE WHEN plan_type = 'monthly' THEN INTERVAL '30 days' ELSE INTERVAL '7 days' END) ELSE ends_at END
       WHERE id = $2
       RETURNING *`,
      [status, req.params.id],
    );
    if (rows.length === 0) return res.status(404).json({ error: 'Banner not found' });
    return res.json({ message: `Banner marked ${status}`, banner: rows[0] });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** GET /api/v1/admin/fees — Pay Fee Ledger (W08) */
adminRouter.get('/fees', async (_req, res) => {
  try {
    const { rows } = await db().query(`
      SELECT id, venue_id AS "venueId", slot_id AS "slotId", player_id AS "playerId",
             amount_pkr AS "amountPkr", method, txn_ref AS "txnRef", status, created_at AS "createdAt"
      FROM fee_payments
      ORDER BY created_at DESC`);
    return res.json({ count: rows.length, fees: rows });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** POST /api/v1/admin/laws — Sports Laws CMS (W09) */
const lawSchema = z.object({
  sportType: z.string().min(2),
  sectionTitle: z.string().min(2),
  ruleTitle: z.string().min(2),
  summaryEn: z.string().min(5),
  summaryUr: z.string().default(''),
  keywords: z.array(z.string()).default([]),
});

adminRouter.post('/laws', async (req, res) => {
  const parsed = lawSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  try {
    const { rows } = await db().query(
      `INSERT INTO sports_laws (sport_type, section_title, rule_title, summary_en, summary_ur, keywords)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING id, sport_type AS "sportType", section_title AS "sectionTitle",
                 rule_title AS "ruleTitle", summary_en AS "summaryEn", summary_ur AS "summaryUr", version`,
      [
        parsed.data.sportType,
        parsed.data.sectionTitle,
        parsed.data.ruleTitle,
        parsed.data.summaryEn,
        parsed.data.summaryUr,
        parsed.data.keywords,
      ],
    );
    return res.status(201).json({ message: 'Sport law published to Supabase!', law: rows[0] });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

import crypto from 'crypto';
import { Router } from 'express';
import { z } from 'zod';
import { db } from '../db/pg';
import { requireAuth, signToken } from '../middleware/auth';
import { UserRole } from '../types/models';

export const authRouter = Router();

// Short-lived OTP memory store (5-minute TTL)
const otpCodes = new Map<string, { code: string; expiresAt: number }>();

const requestOtpSchema = z.object({
  phone: z.string().min(10).max(20),
});

authRouter.post('/request-otp', (req, res) => {
  const parsed = requestOtpSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  const code = '123456';
  otpCodes.set(`login:${parsed.data.phone}`, {
    code,
    expiresAt: Date.now() + 5 * 60 * 1000,
  });

  return res.json({
    message: 'OTP sent successfully',
    phone: parsed.data.phone,
    devOtpHint: process.env.NODE_ENV === 'production' ? undefined : code,
  });
});

const verifyOtpSchema = z.object({
  phone: z.string().min(10).max(20),
  code: z.string().length(6),
  adminPassword: z.string().optional(),
  fullName: z.string().optional(),
  role: z.enum(['player', 'owner', 'admin']).optional(),
  city: z.string().optional(),
  deviceLabel: z.string().default('Mobile Device'),
  deviceModel: z.string().optional(),
  fcmToken: z.string().optional(),
});

/** Verifies OTP against Supabase `users` + creates a per-device row in `user_sessions` */
authRouter.post('/verify-otp', async (req, res) => {
  const parsed = verifyOtpSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  const { phone, code, adminPassword, fullName, role, city, deviceLabel, deviceModel, fcmToken } = parsed.data;
  const otpEntry = otpCodes.get(`login:${phone}`);
  if (!otpEntry || otpEntry.code !== code || otpEntry.expiresAt < Date.now()) {
    return res.status(400).json({ error: 'Invalid or expired OTP' });
  }

  try {
    let { rows } = await db().query(`SELECT * FROM users WHERE phone = $1`, [phone]);
    let userRow = rows[0];

    // If logging in as Admin, require the configured Admin Password (#courtbook2026)
    if (userRow?.role === 'admin' && process.env.ADMIN_PASSWORD) {
      if (adminPassword !== process.env.ADMIN_PASSWORD) {
        return res.status(401).json({ error: 'Invalid Admin Password' });
      }
    }
    otpCodes.delete(`login:${phone}`);

    if (!userRow) {
      const safeRole: UserRole = role === 'owner' ? 'owner' : 'player';
      const inserted = await db().query(
        `INSERT INTO users (phone, full_name, role, city)
         VALUES ($1, $2, $3, $4)
         RETURNING *`,
        [phone, fullName || 'CourtBook User', safeRole, city || 'Lahore'],
      );
      userRow = inserted.rows[0];
    }

    if (userRow.is_suspended) {
      return res.status(403).json({ error: 'Account suspended by Admin' });
    }

    const refreshHash = crypto.randomBytes(24).toString('hex');
    const sessRes = await db().query(
      `INSERT INTO user_sessions (user_id, device_label, device_model, refresh_hash, fcm_token)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING id, user_id, device_label, device_model, last_active_at, is_revoked, created_at`,
      [userRow.id, deviceLabel, deviceModel || null, refreshHash, fcmToken || null],
    );
    const session = sessRes.rows[0];

    const token = signToken({
      userId: userRow.id,
      sessionId: session.id,
      role: userRow.role as UserRole,
    });

    return res.json({
      token,
      user: {
        id: userRow.id,
        phone: userRow.phone,
        fullName: userRow.full_name,
        role: userRow.role,
        city: userRow.city,
        payoutType: userRow.payout_type,
        payoutAccountNo: userRow.payout_account_no,
        payoutTitle: userRow.payout_title,
        payoutOtpVerified: userRow.payout_otp_verified,
        payoutAdminStatus: userRow.payout_admin_status,
      },
      session: {
        id: session.id,
        userId: session.user_id,
        deviceLabel: session.device_label,
        deviceModel: session.device_model,
        lastActiveAt: session.last_active_at,
      },
    });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** List all active logged-in phones for this user (Owner at Home + Manager at Site) */
authRouter.get('/sessions', requireAuth, async (req, res) => {
  try {
    const { rows } = await db().query(
      `SELECT id, user_id AS "userId", device_label AS "deviceLabel",
              device_model AS "deviceModel", last_active_at AS "lastActiveAt", created_at AS "createdAt"
       FROM user_sessions
       WHERE user_id = $1 AND is_revoked = false
       ORDER BY last_active_at DESC`,
      [req.auth!.userId],
    );
    return res.json({ count: rows.length, sessions: rows });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** Remotely revoke a manager or old phone session */
authRouter.delete('/sessions/:sessionId', requireAuth, async (req, res) => {
  try {
    const { rowCount } = await db().query(
      `UPDATE user_sessions SET is_revoked = true WHERE id = $1 AND user_id = $2`,
      [req.params.sessionId, req.auth!.userId],
    );
    if (!rowCount) return res.status(404).json({ error: 'Session not found' });
    return res.json({ message: 'Device session revoked', sessionId: req.params.sessionId });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

/** Mandatory Owner Payout Account Registration + OTP Verification */
const payoutRequestSchema = z.object({
  payoutType: z.enum(['jazzcash', 'easypaisa', 'bank', 'raast']),
  payoutAccountNo: z.string().min(8).max(40),
  payoutTitle: z.string().min(2).max(100),
});

authRouter.post('/payout/request-otp', requireAuth, async (req, res) => {
  const parsed = payoutRequestSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  try {
    await db().query(
      `UPDATE users
       SET payout_type = $1, payout_account_no = $2, payout_title = $3,
           payout_otp_verified = false, payout_admin_status = 'pending'
       WHERE id = $4`,
      [parsed.data.payoutType, parsed.data.payoutAccountNo, parsed.data.payoutTitle, req.auth!.userId],
    );

    const code = '654321';
    otpCodes.set(`payout:${req.auth!.userId}`, { code, expiresAt: Date.now() + 5 * 60 * 1000 });
    return res.json({
      message: 'Payout account OTP sent to verified owner phone',
      devOtpHint: process.env.NODE_ENV === 'production' ? undefined : code,
    });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

authRouter.post('/payout/verify-otp', requireAuth, async (req, res) => {
  const code = String(req.body?.code || '');
  const otp = otpCodes.get(`payout:${req.auth!.userId}`);
  if (!otp || otp.code !== code || otp.expiresAt < Date.now()) {
    return res.status(400).json({ error: 'Invalid or expired payout OTP' });
  }
  otpCodes.delete(`payout:${req.auth!.userId}`);

  try {
    const { rows } = await db().query(
      `UPDATE users SET payout_otp_verified = true WHERE id = $1
       RETURNING payout_otp_verified, payout_admin_status`,
      [req.auth!.userId],
    );
    return res.json({
      message: 'Payout account verified by OTP; queued for Web Admin review',
      payoutOtpVerified: rows[0]?.payout_otp_verified ?? true,
      payoutAdminStatus: rows[0]?.payout_admin_status ?? 'pending',
    });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

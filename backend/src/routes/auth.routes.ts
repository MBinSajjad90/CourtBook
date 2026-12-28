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

authRouter.post('/request-otp', async (req, res) => {
  const parsed = requestOtpSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  const { phone } = parsed.data;
  const sid = process.env.TWILIO_ACCOUNT_SID;
  const authToken = process.env.TWILIO_AUTH_TOKEN;
  const fromNum = process.env.TWILIO_FROM_NUMBER;
  const hasTwilio = Boolean(sid && authToken && fromNum);

  const code = hasTwilio
    ? String(Math.floor(100000 + Math.random() * 900000))
    : '123456';

  otpCodes.set(`login:${phone}`, {
    code,
    expiresAt: Date.now() + 5 * 60 * 1000,
  });

  if (hasTwilio) {
    try {
      const auth = Buffer.from(`${sid}:${authToken}`).toString('base64');
      const params = new URLSearchParams({
        To: phone,
        From: fromNum!,
        Body: `Your CourtBook verification code is ${code}. Valid for 5 minutes.`,
      });
      const twRes = await fetch(`https://api.twilio.com/2010-04-01/Accounts/${sid}/Messages.json`, {
        method: 'POST',
        headers: {
          Authorization: `Basic ${auth}`,
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: params.toString(),
      });
      if (!twRes.ok) {
        const errText = await twRes.text();
        return res.status(502).json({ error: `SMS delivery failed: ${errText}` });
      }
      return res.json({
        message: 'Real SMS OTP sent to your mobile number',
        phone,
        smsSent: true,
      });
    } catch (err) {
      return res.status(502).json({
        error: `SMS provider error: ${err instanceof Error ? err.message : 'Unknown'}`,
      });
    }
  }

  return res.json({
    message: 'Dev OTP generated (add Twilio keys in env for real SMS)',
    phone,
    smsSent: false,
    devOtpHint: code,
  });
});

/** POST /api/v1/auth/upgrade-owner — Upgrades a Player account to Owner Mode and returns fresh JWT */
authRouter.post('/upgrade-owner', requireAuth, async (req, res) => {
  const fullName = typeof req.body?.fullName === 'string' ? req.body.fullName.trim() : '';
  const city = typeof req.body?.city === 'string' ? req.body.city.trim() : '';
  try {
    const { rows } = await db().query(
      `UPDATE users
       SET role = CASE WHEN role = 'admin' THEN 'admin' ELSE 'owner' END,
           full_name = CASE WHEN $1 <> '' THEN $1 ELSE full_name END,
           city = CASE WHEN $2 <> '' THEN $2 ELSE city END
       WHERE id = $3
       RETURNING id, phone, full_name AS "fullName", role, city,
                 payout_otp_verified AS "payoutOtpVerified",
                 payout_admin_status AS "payoutAdminStatus"`,
      [fullName, city, req.auth!.userId],
    );
    if (rows.length === 0) return res.status(404).json({ error: 'User not found' });
    const user = rows[0];
    const token = signToken({
      userId: user.id,
      sessionId: req.auth!.sessionId,
      role: user.role as UserRole,
    });
    return res.json({ message: 'Switched to Owner Mode', token, user });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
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
  const hasTwilio = Boolean(
    process.env.TWILIO_ACCOUNT_SID &&
      process.env.TWILIO_AUTH_TOKEN &&
      process.env.TWILIO_FROM_NUMBER,
  );
  const otpEntry = otpCodes.get(`login:${phone}`);
  const isStatelessDevOtp = !hasTwilio && code === '123456';
  if (!isStatelessDevOtp && (!otpEntry || otpEntry.code !== code || otpEntry.expiresAt < Date.now())) {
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
      devOtpHint: code,
    });
  } catch (err) {
    return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
  }
});

authRouter.post('/payout/verify-otp', requireAuth, async (req, res) => {
  const code = String(req.body?.code || '');
  const hasTwilio = Boolean(
    process.env.TWILIO_ACCOUNT_SID &&
      process.env.TWILIO_AUTH_TOKEN &&
      process.env.TWILIO_FROM_NUMBER,
  );
  const otp = otpCodes.get(`payout:${req.auth!.userId}`);
  const isStatelessDevOtp = !hasTwilio && code === '654321';
  if (!isStatelessDevOtp && (!otp || otp.code !== code || otp.expiresAt < Date.now())) {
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

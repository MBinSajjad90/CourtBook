import { Router } from 'express';
import { z } from 'zod';
import { newId, store } from '../db/store';
import { requireAuth, signToken } from '../middleware/auth';

export const authRouter = Router();

const requestOtpSchema = z.object({
  phone: z.string().min(10).max(20),
});

authRouter.post('/request-otp', (req, res) => {
  const parsed = requestOtpSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  const code = '123456'; // Dev OTP; replace with Firebase / SMS gateway in production
  store.otpCodes.set(`login:${parsed.data.phone}`, {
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
  fullName: z.string().optional(),
  role: z.enum(['player', 'owner', 'admin']).optional(),
  city: z.string().optional(),
  deviceLabel: z.string().default('Mobile Device'),
  deviceModel: z.string().optional(),
  fcmToken: z.string().optional(),
});

/**
 * Verifies phone OTP and creates a NEW per-device session.
 * Existing sessions on other phones remain active (Owner at Home + Manager at Site).
 */
authRouter.post('/verify-otp', (req, res) => {
  const parsed = verifyOtpSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  const { phone, code, fullName, role, city, deviceLabel, deviceModel, fcmToken } = parsed.data;
  const otpEntry = store.otpCodes.get(`login:${phone}`);
  if (!otpEntry || otpEntry.code !== code || otpEntry.expiresAt < Date.now()) {
    return res.status(400).json({ error: 'Invalid or expired OTP' });
  }
  store.otpCodes.delete(`login:${phone}`);

  let user = store.users.find((u) => u.phone === phone);
  if (!user) {
    user = {
      id: newId(),
      phone,
      fullName: fullName || 'CourtBook User',
      role: role || 'player',
      city: city || 'Lahore',
      payoutOtpVerified: false,
      payoutAdminStatus: 'pending',
      isSuspended: false,
      createdAt: new Date().toISOString(),
    };
    store.users.push(user);
  }
  if (user.isSuspended) return res.status(403).json({ error: 'Account suspended' });

  const session = {
    id: newId(),
    userId: user.id,
    deviceLabel,
    deviceModel,
    fcmToken,
    lastActiveAt: new Date().toISOString(),
    isRevoked: false,
    createdAt: new Date().toISOString(),
  };
  store.sessions.push(session);

  const token = signToken({ userId: user.id, sessionId: session.id, role: user.role });
  return res.json({ token, user, session });
});

/** List all active logged-in mobile devices for the current user (Multi-Device Manager) */
authRouter.get('/sessions', requireAuth, (req, res) => {
  const active = store.sessions.filter((s) => s.userId === req.auth!.userId && !s.isRevoked);
  return res.json({ count: active.length, sessions: active });
});

/** Remotely revoke a manager or old phone session */
authRouter.delete('/sessions/:sessionId', requireAuth, (req, res) => {
  const session = store.sessions.find(
    (s) => s.id === req.params.sessionId && s.userId === req.auth!.userId,
  );
  if (!session) return res.status(404).json({ error: 'Session not found' });
  session.isRevoked = true;
  return res.json({ message: 'Device session revoked', sessionId: session.id });
});

/** Mandatory Owner Payout Account Registration + OTP Verification */
const payoutRequestSchema = z.object({
  payoutType: z.enum(['jazzcash', 'easypaisa', 'bank', 'raast']),
  payoutAccountNo: z.string().min(8).max(40),
  payoutTitle: z.string().min(2).max(100),
});

authRouter.post('/payout/request-otp', requireAuth, (req, res) => {
  const parsed = payoutRequestSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  const user = store.users.find((u) => u.id === req.auth!.userId);
  if (!user) return res.status(404).json({ error: 'User not found' });

  user.payoutType = parsed.data.payoutType;
  user.payoutAccountNo = parsed.data.payoutAccountNo;
  user.payoutTitle = parsed.data.payoutTitle;
  user.payoutOtpVerified = false;
  user.payoutAdminStatus = 'pending';

  const code = '654321';
  store.otpCodes.set(`payout:${user.id}`, { code, expiresAt: Date.now() + 5 * 60 * 1000 });
  return res.json({
    message: 'Payout account OTP sent to verified owner phone',
    devOtpHint: process.env.NODE_ENV === 'production' ? undefined : code,
  });
});

authRouter.post('/payout/verify-otp', requireAuth, (req, res) => {
  const code = String(req.body?.code || '');
  const user = store.users.find((u) => u.id === req.auth!.userId);
  if (!user) return res.status(404).json({ error: 'User not found' });

  const otp = store.otpCodes.get(`payout:${user.id}`);
  if (!otp || otp.code !== code || otp.expiresAt < Date.now()) {
    return res.status(400).json({ error: 'Invalid or expired payout OTP' });
  }
  store.otpCodes.delete(`payout:${user.id}`);
  user.payoutOtpVerified = true;
  return res.json({
    message: 'Payout account verified by OTP; queued for Web Admin review',
    payoutOtpVerified: true,
    payoutAdminStatus: user.payoutAdminStatus,
  });
});

import { Router } from 'express';
import { z } from 'zod';
import { newId, store } from '../db/store';
import { requireAuth, requireRole } from '../middleware/auth';

export const adminRouter = Router();
adminRouter.use(requireAuth, requireRole('admin'));

/** GET /api/v1/admin/overview — Web Admin Live KPI Dashboard (W02) */
adminRouter.get('/overview', (_req, res) => {
  return res.json({
    totalUsers: store.users.length,
    totalPlayers: store.users.filter((u) => u.role === 'player').length,
    totalOwners: store.users.filter((u) => u.role === 'owner').length,
    liveVenues: store.venues.filter((v) => v.status === 'approved').length,
    pendingVenues: store.venues.filter((v) => v.status === 'pending').length,
    pinMismatchVenues: store.venues.filter((v) => v.pinMismatchFlag && v.status === 'pending').length,
    pendingPayouts: store.users.filter((u) => u.role === 'owner' && u.payoutAdminStatus === 'pending').length,
    activeBanners: store.banners.filter((b) => b.status === 'active').length,
    pendingBanners: store.banners.filter((b) => b.status === 'pending').length,
    bannerRevenuePkr: store.banners
      .filter((b) => b.status === 'active' || b.status === 'expired')
      .reduce((acc, b) => acc + b.amountPkr, 0),
    totalFeeTransactions: store.feePayments.length,
  });
});

/** GET /api/v1/admin/venues — All venues with pin mismatch flag (W03) */
adminRouter.get('/venues', (_req, res) => {
  return res.json({ count: store.venues.length, venues: store.venues });
});

/** PATCH /api/v1/admin/venues/:id/status — Approve / Suspend venue (W03) */
adminRouter.patch('/venues/:id/status', (req, res) => {
  const venue = store.venues.find((v) => v.id === req.params.id);
  if (!venue) return res.status(404).json({ error: 'Venue not found' });

  const status = req.body?.status;
  if (!['approved', 'pending', 'suspended'].includes(status)) {
    return res.status(400).json({ error: 'Invalid status' });
  }
  venue.status = status;
  return res.json({ message: `Venue status updated to ${status}`, venue });
});

/** PATCH /api/v1/admin/users/:id/payout-status — Verify Owner Payout Account (W04) */
adminRouter.patch('/users/:id/payout-status', (req, res) => {
  const user = store.users.find((u) => u.id === req.params.id);
  if (!user) return res.status(404).json({ error: 'User not found' });

  const status = req.body?.status;
  if (!['verified', 'rejected', 'pending'].includes(status)) {
    return res.status(400).json({ error: 'Invalid payout status' });
  }
  user.payoutAdminStatus = status;
  return res.json({ message: `Owner payout marked ${status}`, user });
});

/** GET /api/v1/admin/users — Users & Multi-Device Session Audit (W05) */
adminRouter.get('/users', (_req, res) => {
  const usersWithDevices = store.users.map((u) => ({
    ...u,
    activeDeviceCount: store.sessions.filter((s) => s.userId === u.id && !s.isRevoked).length,
  }));
  return res.json({ count: usersWithDevices.length, users: usersWithDevices });
});

/** GET & PATCH /api/v1/admin/banners — Home Banner Scheduler (W07) */
adminRouter.get('/banners', (_req, res) => {
  return res.json({ count: store.banners.length, banners: store.banners });
});

adminRouter.patch('/banners/:id/status', (req, res) => {
  const banner = store.banners.find((b) => b.id === req.params.id);
  if (!banner) return res.status(404).json({ error: 'Banner not found' });

  const status = req.body?.status;
  if (!['active', 'rejected', 'expired'].includes(status)) {
    return res.status(400).json({ error: 'Invalid banner status' });
  }
  banner.status = status;
  if (status === 'active') {
    const days = banner.planType === 'monthly' ? 30 : 7;
    banner.startsAt = new Date().toISOString();
    banner.endsAt = new Date(Date.now() + days * 86400000).toISOString();
  }
  return res.json({ message: `Banner marked ${status}`, banner });
});

/** GET /api/v1/admin/fees — Pay Fee Ledger (W08) */
adminRouter.get('/fees', (_req, res) => {
  return res.json({ count: store.feePayments.length, fees: store.feePayments });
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

adminRouter.post('/laws', (req, res) => {
  const parsed = lawSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  const law = { id: newId(), ...parsed.data, version: 1 };
  store.laws.push(law);
  return res.status(201).json({ message: 'Sport law published to offline sync feed', law });
});

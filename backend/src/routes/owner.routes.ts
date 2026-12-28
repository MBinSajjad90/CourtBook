import { Router } from 'express';
import { z } from 'zod';
import { distanceMeters, newId, store } from '../db/store';
import { requireAuth, requireRole } from '../middleware/auth';

export const ownerRouter = Router();
ownerRouter.use(requireAuth, requireRole('owner', 'admin'));

const createVenueSchema = z.object({
  // Mandatory fields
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
  // Optional fields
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

/** POST /api/v1/owner/venues — Register a court (Free Forever) with Pin Mismatch Guard */
ownerRouter.post('/venues', (req, res) => {
  const parsed = createVenueSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  const owner = store.users.find((u) => u.id === req.auth!.userId);
  if (!owner?.payoutOtpVerified) {
    return res.status(400).json({
      error: 'Please add and OTP-verify your Payout Account Number before registering a venue.',
    });
  }

  const d = parsed.data;
  let pinMismatchFlag = false;
  if (d.creatorLat !== undefined && d.creatorLng !== undefined) {
    const mismatchMeters = distanceMeters(d.lat, d.lng, d.creatorLat, d.creatorLng);
    pinMismatchFlag = mismatchMeters > 500;
  }

  const venue = {
    id: newId(),
    ownerId: req.auth!.userId,
    ...d,
    pinMismatchFlag,
    status: 'pending' as const,
    isFeatured: false,
    createdAt: new Date().toISOString(),
  };
  store.venues.push(venue);

  return res.status(201).json({
    message: 'Venue submitted for Web Admin approval (100% Free Listing)',
    pinMismatchFlag,
    venue,
  });
});

const toggleSlotSchema = z.object({
  slotId: z.string(),
  status: z.enum(['free', 'booked', 'deal', 'blocked']),
  discountPct: z.number().int().min(0).max(80).optional(),
});

/** PATCH /api/v1/owner/slots/toggle — 1-Tap Live Slot Board */
ownerRouter.patch('/slots/toggle', (req, res) => {
  const parsed = toggleSlotSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  const slot = store.slots.find((s) => s.id === parsed.data.slotId);
  if (!slot) return res.status(404).json({ error: 'Slot not found' });

  const venue = store.venues.find((v) => v.id === slot.venueId);
  if (!venue || (venue.ownerId !== req.auth!.userId && req.auth!.role !== 'admin')) {
    return res.status(403).json({ error: 'Not authorized for this venue' });
  }

  slot.status = parsed.data.status;
  if (parsed.data.discountPct !== undefined) {
    slot.discountPct = parsed.data.discountPct;
  }

  return res.json({ message: 'Slot updated live', slot });
});

/** GET /api/v1/owner/venues/:id/analytics — Insights visible from Home & Site */
ownerRouter.get('/venues/:id/analytics', (req, res) => {
  const venue = store.venues.find((v) => v.id === req.params.id);
  if (!venue) return res.status(404).json({ error: 'Venue not found' });
  if (venue.ownerId !== req.auth!.userId && req.auth!.role !== 'admin') {
    return res.status(403).json({ error: 'Not authorized' });
  }

  const venueLeads = store.leads.filter((l) => l.venueId === venue.id);
  const count = (t: string) => venueLeads.filter((l) => l.eventType === t).length;
  const fees = store.feePayments.filter((f) => f.venueId === venue.id);

  return res.json({
    venueId: venue.id,
    venueName: venue.name,
    metrics: {
      views: count('view'),
      getNumberTaps: count('get_number'),
      whatsappTaps: count('whatsapp'),
      getLocationTaps: count('location'),
      chatOpens: count('chat'),
      feeSubmissions: fees.length,
      confirmedFeesPkr: fees
        .filter((f) => f.status === 'confirmed')
        .reduce((acc, f) => acc + f.amountPkr, 0),
    },
  });
});

const bannerRentSchema = z.object({
  venueId: z.string(),
  planType: z.enum(['weekly', 'monthly', 'custom']),
  amountPkr: z.number().int().min(1000),
  bannerImgUrl: z.string().url(),
  paymentMethod: z.enum(['jazzcash', 'easypaisa', 'bank', 'raast']),
  paymentProof: z.string().min(3),
});

/** POST /api/v1/owner/banners — Optional Paid Home Screen Main Banner Rent */
ownerRouter.post('/banners', (req, res) => {
  const parsed = bannerRentSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  const venue = store.venues.find((v) => v.id === parsed.data.venueId);
  if (!venue || venue.ownerId !== req.auth!.userId) {
    return res.status(404).json({ error: 'Venue not found for this owner' });
  }

  const banner = {
    id: newId(),
    venueId: venue.id,
    ownerId: req.auth!.userId,
    venueName: venue.name,
    planType: parsed.data.planType,
    amountPkr: parsed.data.amountPkr,
    bannerImgUrl: parsed.data.bannerImgUrl,
    city: venue.city,
    paymentMethod: parsed.data.paymentMethod,
    paymentProof: parsed.data.paymentProof,
    status: 'pending' as const,
    impressions: 0,
    clicks: 0,
    createdAt: new Date().toISOString(),
  };
  store.banners.push(banner);
  return res.status(201).json({ message: 'Home Banner rent request submitted for Admin approval', banner });
});

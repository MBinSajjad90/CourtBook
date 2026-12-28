import { Router } from 'express';
import { z } from 'zod';
import { distanceMeters, newId, store } from '../db/store';

export const venuesRouter = Router();

/**
 * GET /api/v1/venues/nearby?lat=31.55&lng=74.29&radius_km=3&sport=indoor_cricket&free_today=true
 */
venuesRouter.get('/nearby', (req, res) => {
  const lat = Number(req.query.lat);
  const lng = Number(req.query.lng);
  const radiusKm = Number(req.query.radius_km ?? 3);
  const sport = typeof req.query.sport === 'string' ? req.query.sport : undefined;
  const freeTodayOnly = req.query.free_today === 'true';

  if (Number.isNaN(lat) || Number.isNaN(lng)) {
    return res.status(400).json({ error: 'Mandatory GPS coordinates (lat, lng) are required' });
  }

  const results = store.venues
    .filter((v) => v.status === 'approved')
    .map((v) => {
      const meters = distanceMeters(lat, lng, v.lat, v.lng);
      const km = Number((meters / 1000).toFixed(2));
      const freeSlotsToday = store.slots.filter(
        (s) => s.venueId === v.id && (s.status === 'free' || s.status === 'deal'),
      ).length;
      return {
        ...v,
        distanceMeters: meters,
        distanceKm: km,
        notFar: km <= 3.0,
        freeSlotsToday,
      };
    })
    .filter((v) => v.distanceKm <= radiusKm)
    .filter((v) => !sport || sport === 'all' || v.sportType === sport)
    .filter((v) => !freeTodayOnly || v.freeSlotsToday > 0)
    .sort((a, b) => Number(b.isFeatured) - Number(a.isFeatured) || a.distanceKm - b.distanceKm);

  return res.json({ radiusKm, count: results.length, venues: results });
});

/** GET /api/v1/venues/:id — Full venue specs, verified payout info & live slots */
venuesRouter.get('/:id', (req, res) => {
  const venue = store.venues.find((v) => v.id === req.params.id);
  if (!venue) return res.status(404).json({ error: 'Venue not found' });

  const owner = store.users.find((u) => u.id === venue.ownerId);
  const slots = store.slots.filter((s) => s.venueId === venue.id);
  return res.json({
    venue,
    payout: owner?.payoutOtpVerified
      ? {
          payoutType: owner.payoutType,
          payoutAccountNo: owner.payoutAccountNo,
          payoutTitle: owner.payoutTitle,
          verified: owner.payoutAdminStatus === 'verified',
        }
      : null,
    slots,
  });
});

const leadSchema = z.object({
  eventType: z.enum(['view', 'get_number', 'whatsapp', 'location', 'chat', 'pay_fee']),
  userId: z.string().optional(),
  distanceMeters: z.number().int().optional(),
});

/** POST /api/v1/venues/:id/lead — Logs lead ROI & returns contact / location details */
venuesRouter.post('/:id/lead', (req, res) => {
  const venue = store.venues.find((v) => v.id === req.params.id);
  if (!venue) return res.status(404).json({ error: 'Venue not found' });

  const parsed = leadSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  const lead = {
    id: newId(),
    venueId: venue.id,
    userId: parsed.data.userId,
    eventType: parsed.data.eventType,
    distanceMeters: parsed.data.distanceMeters,
    createdAt: new Date().toISOString(),
  };
  store.leads.push(lead);

  return res.status(201).json({
    logged: true,
    leadId: lead.id,
    contact: {
      ownerName: venue.ownerName,
      contactPhone: venue.contactPhone,
      whatsappPhone: venue.whatsappPhone,
      managerName: venue.managerName,
      managerPhone: venue.managerPhone,
    },
    location: {
      lat: venue.lat,
      lng: venue.lng,
      addressText: venue.addressText,
    },
  });
});

/** GET /api/v1/banners/active?city=Lahore */
export const publicRouter = Router();

publicRouter.get('/banners/active', (req, res) => {
  const city = typeof req.query.city === 'string' ? req.query.city : undefined;
  const active = store.banners.filter(
    (b) => b.status === 'active' && (!city || b.city.toLowerCase() === city.toLowerCase()),
  );
  return res.json({ count: active.length, banners: active });
});

/** GET /api/v1/laws — Offline-syncable Sports Laws */
publicRouter.get('/laws', (req, res) => {
  const sport = typeof req.query.sport === 'string' ? req.query.sport : undefined;
  const laws = store.laws.filter((l) => !sport || l.sportType === sport);
  return res.json({ version: 1, count: laws.length, laws });
});

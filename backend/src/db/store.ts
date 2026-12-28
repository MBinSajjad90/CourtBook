import crypto from 'crypto';
import {
  BannerPromotion,
  ChatMessage,
  ChatThread,
  FeePayment,
  LeadEvent,
  SportLaw,
  User,
  UserSession,
  Venue,
  VenueSlot,
} from '../types/models';

export function newId(): string {
  return crypto.randomUUID();
}

/** Haversine distance in meters between two GPS coordinates */
export function distanceMeters(lat1: number, lng1: number, lat2: number, lng2: number): number {
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const R = 6371000;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) * Math.sin(dLng / 2);
  return Math.round(R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a)));
}

const todayStr = new Date().toISOString().slice(0, 10);

class CourtBookStore {
  users: User[] = [
    {
      id: 'u-admin-1',
      phone: '+923000000001',
      fullName: 'CourtBook Admin',
      role: 'admin',
      city: 'Lahore',
      payoutOtpVerified: true,
      payoutAdminStatus: 'verified',
      isSuspended: false,
      createdAt: new Date().toISOString(),
    },
    {
      id: 'u-owner-1',
      phone: '+923001234567',
      fullName: 'Ahmed Khan',
      role: 'owner',
      city: 'Lahore',
      payoutType: 'jazzcash',
      payoutAccountNo: '03001234567',
      payoutTitle: 'Ahmed Khan',
      payoutOtpVerified: true,
      payoutAdminStatus: 'verified',
      isSuspended: false,
      createdAt: new Date().toISOString(),
    },
    {
      id: 'u-player-1',
      phone: '+923009876543',
      fullName: 'Ali Raza',
      role: 'player',
      city: 'Lahore',
      payoutOtpVerified: false,
      payoutAdminStatus: 'pending',
      isSuspended: false,
      createdAt: new Date().toISOString(),
    },
  ];

  sessions: UserSession[] = [
    {
      id: 'sess-owner-home',
      userId: 'u-owner-1',
      deviceLabel: 'Owner Phone (Home)',
      deviceModel: 'Samsung A54',
      lastActiveAt: new Date().toISOString(),
      isRevoked: false,
      createdAt: new Date().toISOString(),
    },
    {
      id: 'sess-manager-site',
      userId: 'u-owner-1',
      deviceLabel: 'Site Manager (At Court)',
      deviceModel: 'Infinix Hot 40',
      lastActiveAt: new Date().toISOString(),
      isRevoked: false,
      createdAt: new Date().toISOString(),
    },
  ];

  otpCodes = new Map<string, { code: string; expiresAt: number }>();

  venues: Venue[] = [
    {
      id: 'v-star-indoor',
      ownerId: 'u-owner-1',
      name: 'Star Indoor Arena',
      ownerName: 'Ahmed Khan',
      managerName: 'Bilal',
      managerPhone: '+923217654321',
      contactPhone: '+923001234567',
      whatsappPhone: '923001234567',
      addressText: 'Plot 12, Main Blvd, Gulshan-e-Ravi, Lahore',
      areaName: 'Gulshan-e-Ravi',
      city: 'Lahore',
      lat: 31.5546,
      lng: 74.2945,
      creatorLat: 31.5547,
      creatorLng: 74.2946,
      pinMismatchFlag: false,
      noOfCourts: 2,
      baseHourlyPkr: 2500,
      sportType: 'indoor_cricket',
      surfaceType: 'mat',
      courtLengthFt: 70,
      courtWidthFt: 12,
      courtHeightFt: 18,
      hasFloodlights: true,
      hasUps: true,
      loadsheddingHours: '2 hrs (4-6 PM)',
      hasGenerator: true,
      generatorHourlyPkr: 500,
      hasCamera: true,
      sportSpecs: { bats: 4, balls: 6, tapes: 3 },
      amenities: { parking: true, water: true, washrooms: true },
      photos: [],
      status: 'approved',
      isFeatured: true,
      createdAt: new Date().toISOString(),
    },
    {
      id: 'v-shuttle-zone',
      ownerId: 'u-owner-1',
      name: 'Shuttle Zone Hall',
      ownerName: 'Faisal Raza',
      managerName: 'Hamza',
      managerPhone: '+923127788990',
      contactPhone: '+923451122334',
      whatsappPhone: '923451122334',
      addressText: 'Block C, Model Town, Lahore',
      areaName: 'Model Town',
      city: 'Lahore',
      lat: 31.542,
      lng: 74.305,
      pinMismatchFlag: false,
      noOfCourts: 3,
      baseHourlyPkr: 1800,
      sportType: 'badminton',
      surfaceType: 'wooden',
      courtLengthFt: 44,
      courtWidthFt: 20,
      courtHeightFt: 28,
      hasFloodlights: true,
      hasUps: true,
      loadsheddingHours: '1 hr/day',
      hasGenerator: true,
      generatorHourlyPkr: 300,
      hasCamera: false,
      sportSpecs: { rackets: 4, shuttles: 'Nylon Included', coveredHall: true },
      amenities: { parking: true, water: true },
      photos: [],
      status: 'approved',
      isFeatured: false,
      createdAt: new Date().toISOString(),
    },
  ];

  slots: VenueSlot[] = [
    { id: 'sl-1', venueId: 'v-star-indoor', sportType: 'indoor_cricket', slotDate: todayStr, startTime: '19:00', endTime: '20:00', status: 'free', pricePkr: 2500, discountPct: 0 },
    { id: 'sl-2', venueId: 'v-star-indoor', sportType: 'indoor_cricket', slotDate: todayStr, startTime: '20:00', endTime: '21:00', status: 'booked', pricePkr: 2500, discountPct: 0 },
    { id: 'sl-3', venueId: 'v-star-indoor', sportType: 'indoor_cricket', slotDate: todayStr, startTime: '21:00', endTime: '22:00', status: 'free', pricePkr: 2500, discountPct: 0 },
    { id: 'sl-4', venueId: 'v-star-indoor', sportType: 'indoor_cricket', slotDate: todayStr, startTime: '22:00', endTime: '23:00', status: 'deal', pricePkr: 2000, discountPct: 20 },
    { id: 'sl-5', venueId: 'v-shuttle-zone', sportType: 'badminton', slotDate: todayStr, startTime: '19:00', endTime: '20:00', status: 'free', pricePkr: 1800, discountPct: 0 },
  ];

  threads: ChatThread[] = [
    {
      id: 'th-1',
      venueId: 'v-star-indoor',
      venueName: 'Star Indoor Arena',
      playerId: 'u-player-1',
      ownerId: 'u-owner-1',
      lastMessageAt: new Date().toISOString(),
    },
  ];

  messages: ChatMessage[] = [
    {
      id: 'msg-1',
      threadId: 'th-1',
      senderId: 'u-player-1',
      body: 'Salam! 9 PM slot free hai aaj?',
      isRead: false,
      createdAt: new Date().toISOString(),
    },
  ];

  feePayments: FeePayment[] = [];
  leads: LeadEvent[] = [];

  banners: BannerPromotion[] = [
    {
      id: 'ban-1',
      venueId: 'v-star-indoor',
      ownerId: 'u-owner-1',
      venueName: 'Star Indoor Arena',
      planType: 'monthly',
      amountPkr: 10000,
      bannerImgUrl: 'https://cdn.courtbook.pk/banners/star-indoor.webp',
      city: 'Lahore',
      paymentMethod: 'jazzcash',
      status: 'active',
      startsAt: new Date().toISOString(),
      endsAt: new Date(Date.now() + 30 * 86400000).toISOString(),
      impressions: 1240,
      clicks: 86,
      createdAt: new Date().toISOString(),
    },
  ];

  laws: SportLaw[] = [
    {
      id: 'law-1',
      sportType: 'indoor_cricket',
      sectionTitle: 'Dismissals',
      ruleTitle: 'Wall Catch (Indoor Cricket)',
      summaryEn: 'A ball hitting the side/back net on the full and caught before touching the floor is NOT out unless agreed locally.',
      summaryUr: 'Indoor mein ball agar seedha net/deewar pe lag ke pakri jaye to out NAHI hota jab tak pehle agree na ho.',
      keywords: ['wall', 'catch', 'net', 'indoor'],
      version: 1,
    },
    {
      id: 'law-2',
      sportType: 'badminton',
      sectionTitle: 'Scoring',
      ruleTitle: 'BWF 21-Point Rally Scoring',
      summaryEn: 'Best of 3 games to 21 points; every rally scores a point. Must win by 2 points at 20-all (cap 30).',
      summaryUr: 'Har game 21 points ka hota hai aur har rally pe point milta hai.',
      keywords: ['21', 'scoring', 'bwf'],
      version: 1,
    },
    {
      id: 'law-3',
      sportType: 'basketball',
      sectionTitle: 'Violations',
      ruleTitle: 'Double Dribble & Traveling',
      summaryEn: 'Stopping your dribble and dribbling again is a Double Dribble; taking >2 steps without dribbling is Traveling.',
      summaryUr: 'Dribble rok kar dobara dribble karna Double Dribble hai; bina dribble 2 se zyada steps Traveling hai.',
      keywords: ['dribble', 'traveling', 'foul'],
      version: 1,
    },
  ];
}

export const store = new CourtBookStore();

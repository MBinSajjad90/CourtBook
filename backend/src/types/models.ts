export type UserRole = 'player' | 'owner' | 'admin';
export type SlotStatus = 'free' | 'booked' | 'deal' | 'blocked';
export type VenueStatus = 'pending' | 'approved' | 'suspended';
export type LeadEventType = 'view' | 'get_number' | 'whatsapp' | 'location' | 'chat' | 'pay_fee';

export interface User {
  id: string;
  phone: string;
  fullName: string;
  role: UserRole;
  city: string;
  payoutType?: 'jazzcash' | 'easypaisa' | 'bank' | 'raast';
  payoutAccountNo?: string;
  payoutTitle?: string;
  payoutOtpVerified: boolean;
  payoutAdminStatus: 'pending' | 'verified' | 'rejected';
  isSuspended: boolean;
  createdAt: string;
}

export interface UserSession {
  id: string;
  userId: string;
  deviceLabel: string;
  deviceModel?: string;
  fcmToken?: string;
  lastActiveAt: string;
  isRevoked: boolean;
  createdAt: string;
}

export interface VenueSlot {
  id: string;
  venueId: string;
  sportType: string;
  slotDate: string;
  startTime: string;
  endTime: string;
  status: SlotStatus;
  pricePkr: number;
  discountPct: number;
}

export interface Venue {
  id: string;
  ownerId: string;
  name: string;
  ownerName: string;
  managerName?: string;
  managerPhone?: string;
  contactPhone: string;
  whatsappPhone?: string;
  addressText: string;
  areaName: string;
  city: string;
  lat: number;
  lng: number;
  creatorLat?: number;
  creatorLng?: number;
  pinMismatchFlag: boolean;
  noOfCourts: number;
  baseHourlyPkr: number;
  sportType: string;
  surfaceType: string;
  courtLengthFt?: number;
  courtWidthFt?: number;
  courtHeightFt?: number;
  hasFloodlights: boolean;
  hasUps: boolean;
  loadsheddingHours?: string;
  hasGenerator: boolean;
  generatorHourlyPkr?: number;
  hasCamera: boolean;
  sportSpecs: Record<string, string | number | boolean>;
  amenities: Record<string, boolean>;
  photos: string[];
  status: VenueStatus;
  isFeatured: boolean;
  createdAt: string;
}

export interface ChatThread {
  id: string;
  venueId: string;
  venueName: string;
  playerId: string;
  ownerId: string;
  lastMessageAt: string;
}

export interface ChatMessage {
  id: string;
  threadId: string;
  senderId: string;
  body: string;
  isRead: boolean;
  createdAt: string;
}

export interface FeePayment {
  id: string;
  venueId: string;
  slotId?: string;
  playerId: string;
  amountPkr: number;
  method: 'jazzcash' | 'easypaisa' | 'raast' | 'bank';
  txnRef: string;
  proofImgUrl?: string;
  status: 'submitted' | 'confirmed' | 'disputed';
  createdAt: string;
}

export interface LeadEvent {
  id: string;
  venueId: string;
  userId?: string;
  eventType: LeadEventType;
  distanceMeters?: number;
  createdAt: string;
}

export interface BannerPromotion {
  id: string;
  venueId: string;
  ownerId: string;
  venueName: string;
  planType: 'weekly' | 'monthly' | 'custom';
  amountPkr: number;
  bannerImgUrl: string;
  city: string;
  paymentMethod?: string;
  paymentProof?: string;
  status: 'pending' | 'active' | 'expired' | 'rejected';
  startsAt?: string;
  endsAt?: string;
  impressions: number;
  clicks: number;
  createdAt: string;
}

export interface SportLaw {
  id: string;
  sportType: string;
  sectionTitle: string;
  ruleTitle: string;
  summaryEn: string;
  summaryUr: string;
  keywords: string[];
  version: number;
}

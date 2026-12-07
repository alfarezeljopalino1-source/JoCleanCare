export type ActiveTab =
  | 'dispatch'
  | 'fleet'
  | 'kos'
  | 'customers'
  | 'finance'
  | 'pricing'
  | 'analytics'
  | 'audit';

export type DiyZone = 'Sleman' | 'Kota Yogyakarta' | 'Bantul' | 'Kulon Progo';

export type BookingStatus =
  | 'confirmed'
  | 'onTheWay'
  | 'inProgress'
  | 'completed'
  | 'cancelled';

export type VerificationStatus = 'verified' | 'pending' | 'suspended';

export type WarrantyStatus = 'none' | 'claimed' | 'reclean' | 'refunded';

export interface CleanerProfile {
  id: string;
  name: string;
  email?: string;
  role: string;
  rating: number;
  totalJobs: number;
  experienceYears: number;
  completionRate: number;
  isVerifiedPoliceRecord: boolean; // SKCK Kepolisian
  isHealthCheckPassed: boolean;
  avatarInitials: string;
  phoneNumber: string;
  zone: string;
  subCluster: DiyZone;
  isOnDuty: boolean;
  verificationStatus: VerificationStatus;
  walletBalance: number;
  bankAccount: string;
}

export interface ActiveBooking {
  orderId: string;
  customerName: string;
  customerPhone: string;
  serviceTitle: string;
  propertyLabel: string;
  scheduleTime: string;
  address: string;
  zone: DiyZone;
  cleanerId?: string;
  cleanerName?: string;
  cleanerAvatar?: string;
  status: BookingStatus;
  totalPrice: number;
  paymentMethod: 'Xendit QRIS' | 'BCA Virtual Account' | 'Mandiri Virtual Account' | 'GoPay E-Wallet' | 'Tunai / Cash';
  paymentStatus: 'paid' | 'pending' | 'refunded';
  xenditRef?: string;
  createdAt: string;
  notes?: string;
  discountCode?: string;
  warrantyStatus?: WarrantyStatus;
  inspectionPassed?: boolean;
  photosCount?: number;
  userRating?: number;
  userReview?: string;
}

export interface ServicePricing {
  id: string;
  title: string;
  category: string;
  basePrice: number;
  priceUnit: string;
  estimatedHours: number;
  isActive: boolean;
}

export interface PromoVoucher {
  id: string;
  code: string;
  title: string;
  discountType: 'percentage' | 'fixed';
  discountValue: number;
  minOrder: number;
  usageCount: number;
  usageLimit: number;
  isActive: boolean;
  expiresAt: string;
  targetSegment: string;
  targetCustomerEmail?: string;
}

export interface RewardCatalogItem {
  id: string;
  title: string;
  category: string;
  coinCost: number;
  redeemedCount: number;
  isActive: boolean;
}

export interface AqiBannerConfig {
  isEnabled: boolean;
  zoneLabel: string;
  aqiScore: number;
  humidityPct: number;
  recommendedService: string;
  headline: string;
}

export interface PayoutRequest {
  id: string;
  cleanerId: string;
  cleanerName: string;
  grossAmount: number;
  platformFeePct: number;
  netAmount: number;
  destination: string;
  requestedAt: string;
  status: 'pending' | 'approved' | 'rejected';
}

export interface KosBulkBooking {
  id: string;
  propertyName: string;
  ownerName: string;
  ownerPhone: string;
  zone: DiyZone;
  roomCount: number;
  turnoverDate: string;
  discountPct: number;
  netTotal: number;
  assignedCleaners: number;
  status: 'pending' | 'scheduled' | 'inProgress' | 'completed';
}

export interface KosIncidentReport {
  id: string;
  propertyName: string;
  room: string;
  issue: string;
  reportedBy: string;
  priority: 'Tinggi' | 'Sedang' | 'Normal';
  status: 'Menunggu Teknisi' | 'Dalam Perbaikan' | 'Selesai Diganti';
  reportedAt: string;
  assignedTechnician?: string;
}

export interface CustomerAccount {
  uid: string;
  fullName: string;
  email: string;
  phoneNumber: string;
  segment: 'Pelanggan' | 'Mahasiswa Kos' | 'Rumah Tangga' | 'Juragan Kos B2B';
  cityArea: string;
  totalOrders: number;
  totalSpent: number;
  joCoins: number;
  cleanStreakWeeks: number;
  accountStatus: 'active' | 'restricted';
  lastOrderAt: string;
}

export interface SupportTicket {
  id: string;
  customerName: string;
  orderId?: string;
  topic: string;
  lastMessage: string;
  priority: 'urgent' | 'normal';
  status: 'open' | 'replied' | 'resolved';
  updatedAt: string;
  adminReply?: string;
}

export interface AuditLog {
  id: string;
  timestamp: string;
  adminName: string;
  action: string;
  targetId: string;
  details: string;
  level: 'info' | 'warning' | 'security';
}

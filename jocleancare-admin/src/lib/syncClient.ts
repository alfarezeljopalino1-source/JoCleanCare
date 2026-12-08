import {
  ActiveBooking,
  AqiBannerConfig,
  AuditLog,
  BookingStatus,
  CleanerProfile,
  CustomerAccount,
  DiyZone,
  KosBulkBooking,
  KosIncidentReport,
  PayoutRequest,
  PromoVoucher,
  RewardCatalogItem,
  ServicePricing,
  SupportTicket,
  VerificationStatus,
  WarrantyStatus,
} from '../types/admin';

const isLocalHost =
  typeof window !== 'undefined' &&
  (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1');

export const SYNC_SERVER_URL =
  import.meta.env.VITE_SYNC_URL ?? (isLocalHost ? 'http://localhost:4100' : '');

export interface SyncedAdminSnapshot {
  version: number;
  bookings: ActiveBooking[];
  cleaners: CleanerProfile[];
  services: ServicePricing[];
  vouchers: PromoVoucher[];
  rewards: RewardCatalogItem[];
  aqiConfig: AqiBannerConfig;
  payouts: PayoutRequest[];
  bulkOrders: KosBulkBooking[];
  incidents: KosIncidentReport[];
  customers: CustomerAccount[];
  tickets: SupportTicket[];
  auditLogs: AuditLog[];
}

export function fromCanonicalZone(raw?: string): DiyZone {
  const lower = String(raw || '').toLowerCase();
  if (lower === 'kotajogja' || lower.includes('kota yogyakarta')) return 'Kota Yogyakarta';
  if (lower === 'bantul' || lower.includes('bantul')) return 'Bantul';
  if (lower === 'kulonprogo' || lower.includes('kulon progo') || lower.includes('gunungkidul')) {
    return 'Kulon Progo';
  }
  return 'Sleman';
}

export function toCanonicalZone(zone: string): string {
  switch (zone) {
    case 'Kota Yogyakarta':
      return 'kotaJogja';
    case 'Bantul':
      return 'bantul';
    case 'Kulon Progo':
      return 'kulonProgo';
    default:
      return 'sleman';
  }
}

export function toCanonicalIncidentStatus(status: KosIncidentReport['status']): string {
  if (status === 'Dalam Perbaikan') return 'fixing';
  if (status === 'Selesai Diganti') return 'done';
  return 'waiting';
}

function fromCanonicalIncidentStatus(raw?: string): KosIncidentReport['status'] {
  if (raw === 'fixing' || raw === 'Dalam Perbaikan') return 'Dalam Perbaikan';
  if (raw === 'done' || raw === 'Selesai Diganti') return 'Selesai Diganti';
  return 'Menunggu Teknisi';
}

function normalizePaymentMethod(raw?: string): ActiveBooking['paymentMethod'] {
  const s = String(raw || '');
  if (s.includes('BCA')) return 'BCA Virtual Account';
  if (s.includes('Mandiri')) return 'Mandiri Virtual Account';
  if (s.includes('GoPay')) return 'GoPay E-Wallet';
  if (s.includes('Tunai') || s.includes('Cash')) return 'Tunai / Cash';
  return 'Xendit QRIS';
}

export function mapRawStateToAdmin(raw: Record<string, any>): SyncedAdminSnapshot {
  const cleaners: CleanerProfile[] = (Array.isArray(raw.cleaners) ? raw.cleaners : []).map(
    (c: Record<string, any>) => {
      const p = c.profile || {};
      return {
        id: String(p.id || c.id || ''),
        name: String(p.name || 'Mitra JoCleanCare'),
        email: String(c.email || ''),
        role: String(p.role || 'Mitra Kebersihan'),
        rating: Number(p.rating ?? 0),
        totalJobs: Number(p.totalJobs ?? 0),
        experienceYears: Number(p.experienceYears ?? 0),
        completionRate: Number(c.completionRate ?? 100),
        isVerifiedPoliceRecord: Boolean(p.isVerifiedPoliceRecord),
        isHealthCheckPassed: Boolean(p.isHealthCheckPassed),
        avatarInitials: String(p.avatarInitials || 'MK'),
        phoneNumber: String(c.phoneNumber || '-'),
        zone: String(c.zoneDetail || fromCanonicalZone(c.subCluster)),
        subCluster: fromCanonicalZone(c.subCluster),
        isOnDuty: Boolean(c.isOnDuty),
        verificationStatus: (c.verificationStatus || 'pending') as VerificationStatus,
        walletBalance: Number(c.walletBalance ?? 0),
        bankAccount: String(c.bankAccount || 'Belum diisi'),
      };
    }
  );

  const bookings: ActiveBooking[] = (Array.isArray(raw.orders) ? raw.orders : []).map(
    (o: Record<string, any>) => {
      const b = o.booking || {};
      const c = b.cleaner || {};
      const cleanerId = c.id && c.id !== 'cleaner_default' ? String(c.id) : undefined;
      const isCancelled = Boolean(o.isCancelled);
      return {
        orderId: String(b.orderId || ''),
        customerName: String(o.customerName || 'Pelanggan'),
        customerPhone: String(o.customerPhone || '-'),
        serviceTitle: String(b.serviceTitle || 'Layanan Kebersihan'),
        propertyLabel: String(b.propertyLabel || '-'),
        scheduleTime: String(b.scheduleTime || 'Hari ini'),
        address: String(b.address || 'DI Yogyakarta'),
        zone: fromCanonicalZone(o.zone),
        cleanerId,
        cleanerName: cleanerId ? String(c.name || '') : undefined,
        cleanerAvatar: cleanerId ? String(c.avatarInitials || 'MK') : undefined,
        status: (isCancelled ? 'cancelled' : b.status || 'confirmed') as BookingStatus,
        totalPrice: Number(b.totalPrice ?? 0),
        paymentMethod: normalizePaymentMethod(b.paymentMethod),
        paymentStatus: (o.paymentStatus || 'paid') as ActiveBooking['paymentStatus'],
        xenditRef: o.xenditRef ? String(o.xenditRef) : undefined,
        createdAt: String(b.createdAt || ''),
        notes: o.notes ? String(o.notes) : undefined,
        discountCode: o.discountCode ? String(o.discountCode) : undefined,
        warrantyStatus: (o.warrantyStatus || 'none') as WarrantyStatus,
        inspectionPassed: Boolean(o.inspectionPassed),
        photosCount: Number(o.photosCount ?? 0),
        userRating: b.userRating != null ? Number(b.userRating) : undefined,
        userReview: b.userReview ? String(b.userReview) : undefined,
      };
    }
  );

  const services: ServicePricing[] = (Array.isArray(raw.services) ? raw.services : []).map(
    (s: Record<string, any>) => ({
      id: String(s.id || ''),
      title: String(s.title || ''),
      category: String(s.category || 'Umum'),
      basePrice: Number(s.basePrice ?? 0),
      priceUnit: String(s.priceUnit || 'per paket'),
      estimatedHours: Number(s.estimatedHours ?? 2),
      isActive: Boolean(s.isActive ?? true),
    })
  );

  const vouchers: PromoVoucher[] = (Array.isArray(raw.vouchers) ? raw.vouchers : []).map(
    (v: Record<string, any>) => ({
      id: String(v.id || ''),
      code: String(v.code || ''),
      title: String(v.title || ''),
      discountType: v.isPercentage === false ? 'fixed' : 'percentage',
      discountValue: Number(v.discountValue ?? 0),
      minOrder: Number(v.minOrder ?? 0),
      usageCount: Number(v.usageCount ?? 0),
      usageLimit: Number(v.usageLimit ?? 100),
      isActive: Boolean(v.isActive ?? true),
      expiresAt: String(v.expiresAt || '2026-12-31'),
      targetSegment: String(v.targetSegment || 'Semua Pengguna'),
      targetCustomerEmail: v.targetCustomerEmail ? String(v.targetCustomerEmail) : undefined,
    })
  );

  const rewards: RewardCatalogItem[] = (Array.isArray(raw.rewards) ? raw.rewards : []).map(
    (r: Record<string, any>) => ({
      id: String(r.id || ''),
      title: String(r.title || ''),
      category: String(r.category || ''),
      coinCost: Number(r.coinCost ?? 0),
      redeemedCount: Number(r.redeemedCount ?? 0),
      isActive: Boolean(r.isActive ?? true),
    })
  );

  const rawAqi = raw.aqiConfig || {};
  const aqiConfig: AqiBannerConfig = {
    isEnabled: Boolean(rawAqi.isEnabled),
    zoneLabel: String(rawAqi.zoneLabel || ''),
    aqiScore: Number(rawAqi.aqiScore ?? 0),
    humidityPct: Number(rawAqi.humidityPct ?? 0),
    recommendedService: String(rawAqi.recommendedService || ''),
    headline: String(rawAqi.headline || ''),
  };

  const payouts: PayoutRequest[] = (Array.isArray(raw.payouts) ? raw.payouts : []).map(
    (p: Record<string, any>) => ({
      id: String(p.id || ''),
      cleanerId: String(p.cleanerId || ''),
      cleanerName: String(p.cleanerName || ''),
      grossAmount: Number(p.grossAmount ?? 0),
      platformFeePct: Number(p.platformFeePct ?? 0),
      netAmount: Number(p.netAmount ?? 0),
      destination: String(p.destination || ''),
      requestedAt: String(p.requestedAt || ''),
      status: (p.status || 'pending') as PayoutRequest['status'],
    })
  );

  const bulkOrders: KosBulkBooking[] = (Array.isArray(raw.bulkOrders) ? raw.bulkOrders : []).map(
    (b: Record<string, any>) => ({
      id: String(b.id || ''),
      propertyName: String(b.propertyName || ''),
      ownerName: String(b.ownerName || ''),
      ownerPhone: String(b.ownerPhone || ''),
      zone: fromCanonicalZone(b.zone),
      roomCount: Number(b.roomCount ?? 0),
      turnoverDate: String(b.turnoverDate || ''),
      discountPct: Number(b.discountPct ?? 0),
      netTotal: Number(b.netTotal ?? 0),
      assignedCleaners: Number(b.assignedCleaners ?? 0),
      status: (b.status || 'pending') as KosBulkBooking['status'],
    })
  );

  const incidents: KosIncidentReport[] = (Array.isArray(raw.incidents) ? raw.incidents : []).map(
    (i: Record<string, any>) => ({
      id: String(i.id || ''),
      propertyName: String(i.propertyName || ''),
      room: String(i.room || ''),
      issue: String(i.issue || ''),
      reportedBy: String(i.reportedBy || ''),
      priority: (i.priority || 'Sedang') as KosIncidentReport['priority'],
      status: fromCanonicalIncidentStatus(i.status),
      reportedAt: String(i.reportedAt || ''),
      assignedTechnician: i.assignedTechnician ? String(i.assignedTechnician) : undefined,
    })
  );

  const customers: CustomerAccount[] = (Array.isArray(raw.customers) ? raw.customers : []).map(
    (c: Record<string, any>) => ({
      uid: String(c.uid || ''),
      fullName: String(c.fullName || 'Pelanggan'),
      email: String(c.email || ''),
      phoneNumber: String(c.phoneNumber || '-'),
      segment: (c.segment || 'Pelanggan') as CustomerAccount['segment'],
      cityArea: String(c.cityArea || '-'),
      totalOrders: Number(c.totalOrders ?? 0),
      totalSpent: Number(c.totalSpent ?? 0),
      joCoins: Number(c.joCoins ?? 0),
      cleanStreakWeeks: Number(c.cleanStreakWeeks ?? 0),
      accountStatus: c.isActive === false ? 'restricted' : 'active',
      lastOrderAt: String(c.lastOrderAt || '-'),
    })
  );

  const tickets: SupportTicket[] = (Array.isArray(raw.tickets) ? raw.tickets : []).map(
    (t: Record<string, any>) => ({
      id: String(t.id || ''),
      customerName: String(t.customerName || 'Pelanggan'),
      orderId: t.orderId ? String(t.orderId) : undefined,
      topic: String(t.topic || ''),
      lastMessage: String(t.lastMessage || ''),
      priority: t.isUrgent ? 'urgent' : 'normal',
      status: (t.status || 'open') as SupportTicket['status'],
      updatedAt: String(t.updatedAt || ''),
      adminReply: t.adminReply ? String(t.adminReply) : undefined,
    })
  );

  const auditLogs: AuditLog[] = (Array.isArray(raw.auditLogs) ? raw.auditLogs : []).map(
    (a: Record<string, any>) => ({
      id: String(a.id || ''),
      timestamp: String(a.timestamp || ''),
      adminName: String(a.adminName || ''),
      action: String(a.action || ''),
      targetId: String(a.targetId || ''),
      details: String(a.details || ''),
      level: (a.level || 'info') as AuditLog['level'],
    })
  );

  return {
    version: Number(raw.version ?? 0),
    bookings,
    cleaners,
    services,
    vouchers,
    rewards,
    aqiConfig,
    payouts,
    bulkOrders,
    incidents,
    customers,
    tickets,
    auditLogs,
  };
}

export async function dispatchSyncAction(
  type: string,
  payload: Record<string, any> = {}
): Promise<SyncedAdminSnapshot | null> {
  try {
    const res = await fetch(`${SYNC_SERVER_URL}/api/action`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ type, payload }),
    });
    if (!res.ok) return null;
    const json = await res.json();
    if (json?.state) {
      return mapRawStateToAdmin(json.state);
    }
    return null;
  } catch {
    return null;
  }
}

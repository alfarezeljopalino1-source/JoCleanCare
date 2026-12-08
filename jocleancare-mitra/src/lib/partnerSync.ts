export type DiyZoneKey = 'sleman' | 'kotaJogja' | 'bantul' | 'kulonProgo';
export type VerificationStatus = 'verified' | 'pending' | 'suspended';
export type OrderStatus = 'confirmed' | 'onTheWay' | 'inProgress' | 'completed';

export const ZONE_OPTIONS: { key: DiyZoneKey; label: string; hint: string }[] = [
  { key: 'sleman', label: 'Sleman Utara', hint: 'UGM, Pogung, Seturan, Jakal' },
  { key: 'kotaJogja', label: 'Kota Yogyakarta', hint: 'Malioboro, Kotabaru, Umbulharjo' },
  { key: 'bantul', label: 'Bantul & Selatan', hint: 'Kasihan, Sewon, UMY, Banguntapan' },
  { key: 'kulonProgo', label: 'Kulon Progo & GK', hint: 'Wates, Wonosari & sekitarnya' },
];

export function zoneLabel(key: string): string {
  const found = ZONE_OPTIONS.find((z) => z.key === key);
  if (found) return found.label;
  return 'Sleman Utara';
}

export interface PartnerAccount {
  id: string;
  name: string;
  email: string;
  role: string;
  rating: number;
  totalJobs: number;
  experienceYears: number;
  isVerifiedPoliceRecord: boolean;
  isHealthCheckPassed: boolean;
  avatarInitials: string;
  phoneNumber: string;
  zoneDetail: string;
  subCluster: DiyZoneKey;
  isOnDuty: boolean;
  verificationStatus: VerificationStatus;
  completionRate: number;
  walletBalance: number;
  bankAccount: string;
}

export interface PartnerChatMessage {
  sender: string;
  senderName?: string;
  text: string;
  time: string;
}

export interface PartnerOrder {
  orderId: string;
  serviceTitle: string;
  propertyLabel: string;
  scheduleTime: string;
  address: string;
  customerName: string;
  customerPhone: string;
  zone: DiyZoneKey;
  cleanerId: string;
  cleanerName: string;
  status: OrderStatus;
  isAssigned: boolean;
  isCancelled: boolean;
  totalPrice: number;
  paymentMethod: string;
  warrantyStatus: string;
  notes?: string;
  userRating?: number;
  userReview?: string;
  createdAt: string;
  chatMessages: PartnerChatMessage[];
}

export interface PartnerPayout {
  id: string;
  cleanerId: string;
  cleanerName: string;
  grossAmount: number;
  netAmount: number;
  destination: string;
  requestedAt: string;
  status: 'pending' | 'approved' | 'rejected';
}

export interface PartnerSnapshot {
  version: number;
  partners: PartnerAccount[];
  orders: PartnerOrder[];
  payouts: PartnerPayout[];
  customerEmails: string[];
}

const isLocalHost =
  typeof window !== 'undefined' &&
  (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1');

export const SYNC_SERVER_URL =
  import.meta.env.VITE_SYNC_URL ?? (isLocalHost ? 'http://localhost:4100' : '');
export const ADMIN_EMAIL = 'alfarezeljopalino1@gmail.com';
export const PLATFORM_FEE_RATE = 0.15;

export function partnerNetShare(gross: number): number {
  return Math.round(gross * (1 - PLATFORM_FEE_RATE));
}

export function formatRupiah(amount: number): string {
  return `Rp ${Math.round(amount).toLocaleString('id-ID')}`;
}

export function normalizePhoneDigits(phone?: string): string {
  const digits = String(phone || '').replace(/\D/g, '');
  if (!digits) return '';
  if (digits.startsWith('62')) return digits.slice(2);
  if (digits.startsWith('0')) return digits.slice(1);
  return digits;
}

export function formatPhoneE164Id(raw: string): string {
  const d = normalizePhoneDigits(raw);
  return d ? `+62${d}` : '';
}

export function sanitizeWhatsapp(phone?: string): string {
  const d = normalizePhoneDigits(phone);
  return d ? `62${d}` : '';
}

function normalizeZoneKey(raw?: string): DiyZoneKey {
  const lower = String(raw || '').toLowerCase();
  if (lower === 'kotajogja' || lower.includes('kota yogyakarta')) return 'kotaJogja';
  if (lower === 'bantul' || lower.includes('bantul')) return 'bantul';
  if (lower === 'kulonprogo' || lower.includes('kulon progo') || lower.includes('gunungkidul')) {
    return 'kulonProgo';
  }
  return 'sleman';
}

export function parsePartnerSnapshot(raw: Record<string, any>): PartnerSnapshot {
  const partners: PartnerAccount[] = (Array.isArray(raw.cleaners) ? raw.cleaners : []).map(
    (c: Record<string, any>) => {
      const p = c.profile || {};
      return {
        id: String(p.id || c.id || ''),
        name: String(p.name || 'Mitra JoCleanCare'),
        email: String(c.email || '').trim().toLowerCase(),
        role: String(p.role || 'Mitra Kebersihan'),
        rating: Number(p.rating ?? 0),
        totalJobs: Number(p.totalJobs ?? 0),
        experienceYears: Number(p.experienceYears ?? 0),
        isVerifiedPoliceRecord: Boolean(p.isVerifiedPoliceRecord),
        isHealthCheckPassed: Boolean(p.isHealthCheckPassed),
        avatarInitials: String(p.avatarInitials || 'MK'),
        phoneNumber: String(c.phoneNumber || '-'),
        zoneDetail: String(c.zoneDetail || zoneLabel(c.subCluster)),
        subCluster: normalizeZoneKey(c.subCluster),
        isOnDuty: Boolean(c.isOnDuty),
        verificationStatus: (c.verificationStatus || 'pending') as VerificationStatus,
        completionRate: Number(c.completionRate ?? 100),
        walletBalance: Number(c.walletBalance ?? 0),
        bankAccount: String(c.bankAccount || 'Belum diisi'),
      };
    }
  );

  const orders: PartnerOrder[] = (Array.isArray(raw.orders) ? raw.orders : []).map(
    (o: Record<string, any>) => {
      const b = o.booking || {};
      const c = b.cleaner || {};
      return {
        orderId: String(b.orderId || ''),
        serviceTitle: String(b.serviceTitle || 'Layanan Kebersihan'),
        propertyLabel: String(b.propertyLabel || '-'),
        scheduleTime: String(b.scheduleTime || 'Hari ini'),
        address: String(b.address || 'DI Yogyakarta'),
        customerName: String(o.customerName || 'Pelanggan'),
        customerPhone: String(o.customerPhone || '-'),
        zone: normalizeZoneKey(o.zone),
        cleanerId: String(c.id || 'cleaner_default'),
        cleanerName: String(c.name || ''),
        status: (b.status || 'confirmed') as OrderStatus,
        isAssigned: Boolean(o.isAssigned),
        isCancelled: Boolean(o.isCancelled),
        totalPrice: Number(b.totalPrice ?? 0),
        paymentMethod: String(b.paymentMethod || 'QRIS Real-Time'),
        warrantyStatus: String(o.warrantyStatus || 'none'),
        notes: o.notes ? String(o.notes) : undefined,
        userRating: b.userRating != null ? Number(b.userRating) : undefined,
        userReview: b.userReview ? String(b.userReview) : undefined,
        createdAt: String(b.createdAt || ''),
        chatMessages: Array.isArray(o.chatMessages)
          ? o.chatMessages.map((m: Record<string, any>) => ({
              sender: String(m.sender || 'customer'),
              senderName: m.senderName ? String(m.senderName) : undefined,
              text: String(m.text || ''),
              time: String(m.time || ''),
            }))
          : [],
      };
    }
  );

  const payouts: PartnerPayout[] = (Array.isArray(raw.payouts) ? raw.payouts : []).map(
    (p: Record<string, any>) => ({
      id: String(p.id || ''),
      cleanerId: String(p.cleanerId || ''),
      cleanerName: String(p.cleanerName || ''),
      grossAmount: Number(p.grossAmount ?? 0),
      netAmount: Number(p.netAmount ?? 0),
      destination: String(p.destination || ''),
      requestedAt: String(p.requestedAt || ''),
      status: (p.status || 'pending') as PartnerPayout['status'],
    })
  );

  const customerEmails: string[] = (Array.isArray(raw.customers) ? raw.customers : [])
    .map((c: Record<string, any>) => String(c.email || '').trim().toLowerCase())
    .filter(Boolean);

  return {
    version: Number(raw.version ?? 0),
    partners,
    orders,
    payouts,
    customerEmails,
  };
}

export function findPartnerByIdentifier(
  partners: PartnerAccount[],
  identifier: string
): PartnerAccount | null {
  const clean = identifier.trim();
  if (!clean) return null;
  if (clean.includes('@')) {
    const email = clean.toLowerCase();
    return partners.find((p) => p.email === email) || null;
  }
  const key = normalizePhoneDigits(clean);
  if (!key) return null;
  return partners.find((p) => normalizePhoneDigits(p.phoneNumber) === key) || null;
}

export async function dispatchPartnerAction(
  type: string,
  payload: Record<string, any> = {}
): Promise<{ ok: boolean; error?: string; snapshot?: PartnerSnapshot; partner?: PartnerAccount }> {
  try {
    const res = await fetch(`${SYNC_SERVER_URL}/api/action`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ type, payload }),
    });
    const json = await res.json();
    const snapshot = json?.state ? parsePartnerSnapshot(json.state) : undefined;
    const partner = snapshot && json?.partner?.email
      ? snapshot.partners.find((p) => p.email === String(json.partner.email).toLowerCase())
      : undefined;
    if (!res.ok || json.ok === false) {
      return { ok: false, error: json.error || 'Aksi gagal diproses.', snapshot };
    }
    return { ok: true, snapshot, partner };
  } catch {
    return {
      ok: false,
      error: 'Gagal terhubung ke Sync Server (:4100). Pastikan server sinkronisasi sedang berjalan.',
    };
  }
}

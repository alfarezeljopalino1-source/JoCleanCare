import { BookingStatus, DiyZone } from '../types/admin';

export const DIY_ZONES: DiyZone[] = [
  'Sleman',
  'Kota Yogyakarta',
  'Bantul',
  'Kulon Progo',
];

export const PLATFORM_FEE_RATE = 0.15;

export function formatRupiah(amount: number): string {
  const safe = Number.isFinite(amount) ? Math.round(amount) : 0;
  return `Rp ${safe.toLocaleString('id-ID')}`;
}

export function formatCompactRupiah(amount: number): string {
  if (amount >= 1_000_000_000) {
    return `Rp ${(amount / 1_000_000_000).toFixed(2)} M`;
  }
  if (amount >= 1_000_000) {
    return `Rp ${(amount / 1_000_000).toFixed(1)} jt`;
  }
  if (amount >= 1_000) {
    return `Rp ${Math.round(amount / 1_000)} rb`;
  }
  return formatRupiah(amount);
}

export function formatWibNow(): string {
  const now = new Date();
  const datePart = now.toISOString().slice(0, 10);
  const timePart = now.toLocaleTimeString('id-ID', {
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit',
    hour12: false,
  });
  return `${datePart} ${timePart} WIB`;
}

export function sanitizeWhatsappNumber(phone: string): string {
  const digits = phone.replace(/[^0-9]/g, '');
  if (digits.startsWith('0')) {
    return `62${digits.slice(1)}`;
  }
  return digits;
}

export const BOOKING_STATUS_META: Record<
  BookingStatus,
  { label: string; shortLabel: string; tone: 'amber' | 'sky' | 'pine' | 'emerald' | 'rose' }
> = {
  confirmed: {
    label: 'Menunggu Mitra',
    shortLabel: 'Menunggu',
    tone: 'amber',
  },
  onTheWay: {
    label: 'Menuju Lokasi',
    shortLabel: 'OTW',
    tone: 'sky',
  },
  inProgress: {
    label: 'Sedang Dibersihkan',
    shortLabel: 'Berjalan',
    tone: 'pine',
  },
  completed: {
    label: 'Selesai',
    shortLabel: 'Selesai',
    tone: 'emerald',
  },
  cancelled: {
    label: 'Dibatalkan',
    shortLabel: 'Batal',
    tone: 'rose',
  },
};

export const PAYMENT_STATUS_META: Record<
  'paid' | 'pending' | 'refunded',
  { label: string; tone: 'emerald' | 'amber' | 'rose' }
> = {
  paid: { label: 'Lunas', tone: 'emerald' },
  pending: { label: 'Menunggu Bayar', tone: 'amber' },
  refunded: { label: 'Refunded', tone: 'rose' },
};

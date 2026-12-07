import React, { useMemo, useState } from 'react';
import {
  AlertCircle,
  Camera,
  CheckCircle2,
  ClipboardCheck,
  ExternalLink,
  MapPin,
  Plus,
  RotateCcw,
  Star,
} from 'lucide-react';
import {
  ActiveBooking,
  BookingStatus,
  CleanerProfile,
  DiyZone,
  ServicePricing,
  WarrantyStatus,
} from '../../types/admin';
import {
  BOOKING_STATUS_META,
  DIY_ZONES,
  PAYMENT_STATUS_META,
  PLATFORM_FEE_RATE,
  formatCompactRupiah,
  formatRupiah,
  sanitizeWhatsappNumber,
} from '../../lib/format';
import { StatusPill } from '../common/StatusPill';
import { TelemetryStrip } from '../common/TelemetryStrip';
import { SlideDrawer } from '../common/SlideDrawer';

interface LiveDispatchTabProps {
  bookings: ActiveBooking[];
  cleaners: CleanerProfile[];
  services: ServicePricing[];
  searchQuery: string;
  onUpdateStatus: (orderId: string, newStatus: BookingStatus) => void;
  onAssignCleaner: (orderId: string, cleanerId: string) => void;
  onCreateBooking: (newBooking: Partial<ActiveBooking>) => void;
  onResolveWarranty: (orderId: string, resolution: WarrantyStatus) => void;
}

export const LiveDispatchTab: React.FC<LiveDispatchTabProps> = ({
  bookings,
  cleaners,
  services,
  searchQuery,
  onUpdateStatus,
  onAssignCleaner,
  onCreateBooking,
  onResolveWarranty,
}) => {
  const [selectedStatus, setSelectedStatus] = useState<string>('all');
  const [selectedZone, setSelectedZone] = useState<string>('all');
  const [selectedOrderId, setSelectedOrderId] = useState<string | null>(null);
  const [showCreateModal, setShowCreateModal] = useState<boolean>(false);

  const [newCustName, setNewCustName] = useState('');
  const [newCustPhone, setNewCustPhone] = useState('');
  const [newServiceTitle, setNewServiceTitle] = useState(
    services[0]?.title || 'Pembersihan Kamar Kos'
  );
  const [newAddress, setNewAddress] = useState('');
  const [newZone, setNewZone] = useState<DiyZone>('Sleman');
  const [newPrice, setNewPrice] = useState(services[0]?.basePrice || 85000);
  const [newCleanerId, setNewCleanerId] = useState('');

  const selectedBooking = useMemo(
    () => bookings.find((b) => b.orderId === selectedOrderId) || null,
    [bookings, selectedOrderId]
  );

  const verifiedCleaners = useMemo(
    () => cleaners.filter((c) => c.verificationStatus === 'verified'),
    [cleaners]
  );

  const filteredBookings = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    return bookings.filter((b) => {
      if (selectedStatus === 'warranty') {
        if (b.warrantyStatus !== 'claimed') return false;
      } else if (selectedStatus !== 'all' && b.status !== selectedStatus) {
        return false;
      }
      if (selectedZone !== 'all' && b.zone !== selectedZone) return false;
      if (!q) return true;
      return (
        b.orderId.toLowerCase().includes(q) ||
        b.customerName.toLowerCase().includes(q) ||
        b.address.toLowerCase().includes(q) ||
        b.serviceTitle.toLowerCase().includes(q) ||
        (b.cleanerName?.toLowerCase().includes(q) ?? false)
      );
    });
  }, [bookings, selectedStatus, selectedZone, searchQuery]);

  const metrics = useMemo(() => {
    const active = bookings.filter(
      (b) => b.status !== 'completed' && b.status !== 'cancelled'
    );
    const unassigned = active.filter((b) => !b.cleanerId).length;
    const warrantyOpen = bookings.filter((b) => b.warrantyStatus === 'claimed').length;
    const gmv = bookings
      .filter((b) => b.status !== 'cancelled')
      .reduce((acc, b) => acc + b.totalPrice, 0);

    return [
      {
        label: 'Order aktif di lapangan',
        value: String(active.length),
        detail: `${bookings.filter((b) => b.status === 'inProgress').length} sedang dibersihkan sekarang`,
        tone: 'pine' as const,
      },
      {
        label: 'Belum dapat mitra',
        value: String(unassigned),
        detail: unassigned > 0 ? 'Segera tugaskan mitra terdekat' : 'Semua order aktif sudah bertuan',
        tone: unassigned > 0 ? ('amber' as const) : ('default' as const),
      },
      {
        label: 'Klaim garansi 24 jam',
        value: String(warrantyOpen),
        detail: warrantyOpen > 0 ? 'Perlu tindakan re-clean atau refund' : 'Tidak ada komplain terbuka',
        tone: warrantyOpen > 0 ? ('rose' as const) : ('default' as const),
      },
      {
        label: 'Total nilai transaksi',
        value: formatCompactRupiah(gmv),
        detail: `${bookings.filter((b) => b.paymentStatus === 'paid').length} dari ${bookings.length} order sudah lunas`,
      },
    ];
  }, [bookings]);

  const handleCreateSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!newCustName.trim() || !newAddress.trim()) return;

    const assigned = cleaners.find((c) => c.id === newCleanerId);
    onCreateBooking({
      customerName: newCustName.trim(),
      customerPhone: newCustPhone.trim() || '+62 812-0000-1111',
      serviceTitle: newServiceTitle,
      propertyLabel: 'Order manual via operator',
      scheduleTime: 'Hari ini, segera',
      address: newAddress.trim(),
      zone: newZone,
      totalPrice: Number(newPrice) || 85000,
      cleanerId: assigned?.id,
      cleanerName: assigned?.name,
      cleanerAvatar: assigned?.avatarInitials,
      status: 'confirmed',
      paymentMethod: 'Xendit QRIS',
      paymentStatus: 'paid',
    });

    setShowCreateModal(false);
    setNewCustName('');
    setNewCustPhone('');
    setNewAddress('');
    setNewCleanerId('');
  };

  return (
    <div className="space-y-4">
      <TelemetryStrip items={metrics} />

      {/* Filter & Action Toolbar */}
      <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-3 border border-[#DCE3E0] bg-white rounded-md px-3.5 py-2.5">
        <div className="flex items-center gap-1.5 flex-wrap">
          {[
            { id: 'all', label: `Semua (${bookings.length})` },
            { id: 'confirmed', label: 'Menunggu' },
            { id: 'onTheWay', label: 'OTW' },
            { id: 'inProgress', label: 'Berjalan' },
            { id: 'completed', label: 'Selesai' },
            {
              id: 'warranty',
              label: `Garansi (${bookings.filter((b) => b.warrantyStatus === 'claimed').length})`,
            },
          ].map((pill) => {
            const active = selectedStatus === pill.id;
            return (
              <button
                key={pill.id}
                type="button"
                onClick={() => setSelectedStatus(pill.id)}
                className={`rounded px-2.5 py-1 text-xs font-medium transition-colors border ${
                  active
                    ? 'border-[#0F766E] bg-[#E6F3F1] text-[#0F766E]'
                    : 'border-transparent bg-[#F6F8F7] text-[#526360] hover:text-[#0F1D1B]'
                }`}
              >
                {pill.label}
              </button>
            );
          })}
        </div>

        <div className="flex items-center gap-2 flex-wrap">
          <select
            value={selectedZone}
            onChange={(e) => setSelectedZone(e.target.value)}
            aria-label="Filter wilayah DIY"
            className="rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 text-xs text-[#0F1D1B] focus:border-[#0F766E] focus:bg-white focus:outline-none"
          >
            <option value="all">Semua wilayah DIY</option>
            {DIY_ZONES.map((z) => (
              <option key={z} value={z}>
                {z}
              </option>
            ))}
          </select>

          <button
            type="button"
            onClick={() => setShowCreateModal(true)}
            className="inline-flex items-center gap-1.5 rounded bg-[#0F766E] hover:bg-[#115E59] px-3 py-1.5 text-xs font-semibold text-white transition-colors"
          >
            <Plus className="h-3.5 w-3.5" />
            <span>Buat order instan</span>
          </button>
        </div>
      </div>

      {/* Architectural Order Ledger */}
      <div className="border border-[#DCE3E0] bg-white rounded-md overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full border-collapse text-left text-xs">
            <thead>
              <tr className="border-b border-[#DCE3E0] bg-[#F6F8F7] text-[11px] font-semibold text-[#526360]">
                <th className="py-2.5 px-3.5">Order & jadwal</th>
                <th className="py-2.5 px-3.5">Pelanggan & alamat</th>
                <th className="py-2.5 px-3.5">Layanan</th>
                <th className="py-2.5 px-3.5">Mitra bertugas</th>
                <th className="py-2.5 px-3.5 text-right">Total & bayar</th>
                <th className="py-2.5 px-3.5">Status</th>
                <th className="py-2.5 px-3.5 text-right">Tindakan</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#E7ECEA]">
              {filteredBookings.length === 0 ? (
                <tr>
                  <td colSpan={7} className="py-10 text-center text-xs text-[#526360]">
                    Tidak ada order yang cocok dengan filter atau kata kunci saat ini.
                  </td>
                </tr>
              ) : (
                filteredBookings.map((b) => {
                  const statusMeta = BOOKING_STATUS_META[b.status];
                  const payMeta = PAYMENT_STATUS_META[b.paymentStatus];
                  return (
                    <tr
                      key={b.orderId}
                      onClick={() => setSelectedOrderId(b.orderId)}
                      className="hover:bg-[#F6F8F7]/80 transition-colors cursor-pointer"
                    >
                      <td className="py-3 px-3.5 align-top whitespace-nowrap">
                        <div className="font-mono font-semibold text-[#0F766E]">
                          {b.orderId}
                        </div>
                        <div className="text-[11px] text-[#526360] mt-0.5">{b.scheduleTime}</div>
                      </td>

                      <td className="py-3 px-3.5 align-top max-w-[230px]">
                        <div className="font-semibold text-[#0F1D1B] truncate">
                          {b.customerName}
                        </div>
                        <div
                          className="text-[11px] text-[#526360] flex items-center gap-1 mt-0.5 truncate"
                          title={b.address}
                        >
                          <MapPin className="h-3 w-3 shrink-0 text-[#647571]" />
                          <span className="truncate">{b.address}</span>
                        </div>
                      </td>

                      <td className="py-3 px-3.5 align-top max-w-[200px]">
                        <div className="font-medium text-[#0F1D1B] truncate">
                          {b.serviceTitle}
                        </div>
                        <div className="text-[11px] text-[#526360] truncate mt-0.5">
                          {b.propertyLabel}
                        </div>
                      </td>

                      <td
                        className="py-3 px-3.5 align-top"
                        onClick={(e) => e.stopPropagation()}
                      >
                        {b.cleanerName ? (
                          <div className="flex items-center gap-2">
                            <span className="flex h-6 w-6 shrink-0 items-center justify-center rounded bg-[#EDF1EF] border border-[#DCE3E0] text-[10px] font-bold text-[#0F766E]">
                              {b.cleanerAvatar || 'MK'}
                            </span>
                            <span className="font-medium text-[#0F1D1B] whitespace-nowrap">
                              {b.cleanerName}
                            </span>
                          </div>
                        ) : (
                          <select
                            defaultValue=""
                            aria-label={`Tugaskan mitra untuk ${b.orderId}`}
                            onChange={(e) => {
                              if (e.target.value) onAssignCleaner(b.orderId, e.target.value);
                            }}
                            className="rounded border border-[#FDE68A] bg-[#FEF7EC] px-2 py-1 text-[11px] font-medium text-[#B45309] focus:border-[#0F766E] focus:outline-none"
                          >
                            <option value="">Tugaskan mitra...</option>
                            {verifiedCleaners.map((c) => (
                              <option key={c.id} value={c.id}>
                                {c.name} ({c.subCluster})
                              </option>
                            ))}
                          </select>
                        )}
                      </td>

                      <td className="py-3 px-3.5 align-top text-right whitespace-nowrap">
                        <div className="font-mono font-semibold text-[#0F1D1B]">
                          {formatRupiah(b.totalPrice)}
                        </div>
                        <div className="text-[11px] text-[#526360] mt-0.5">
                          {b.paymentMethod} ({payMeta.label})
                        </div>
                      </td>

                      <td className="py-3 px-3.5 align-top whitespace-nowrap">
                        <div className="flex flex-col items-start gap-1">
                          <StatusPill label={statusMeta.label} tone={statusMeta.tone} />
                          {b.warrantyStatus === 'claimed' && (
                            <StatusPill label="Klaim garansi" tone="rose" />
                          )}
                        </div>
                      </td>

                      <td
                        className="py-3 px-3.5 align-top text-right whitespace-nowrap"
                        onClick={(e) => e.stopPropagation()}
                      >
                        <button
                          type="button"
                          onClick={() => setSelectedOrderId(b.orderId)}
                          className="rounded border border-[#DCE3E0] bg-white px-2.5 py-1 text-[11px] font-medium text-[#0F1D1B] hover:bg-[#F6F8F7]"
                        >
                          Periksa
                        </button>
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Right-Hand Order Inspection Drawer */}
      <SlideDrawer
        open={Boolean(selectedBooking)}
        onClose={() => setSelectedOrderId(null)}
        title={selectedBooking ? `Order ${selectedBooking.orderId}` : ''}
        subtitle={
          selectedBooking
            ? `Dibuat ${selectedBooking.createdAt} • Wilayah ${selectedBooking.zone}`
            : undefined
        }
        badge={
          selectedBooking ? (
            <StatusPill
              label={BOOKING_STATUS_META[selectedBooking.status].label}
              tone={BOOKING_STATUS_META[selectedBooking.status].tone}
            />
          ) : null
        }
        footer={
          selectedBooking && (
            <>
              {selectedBooking.status !== 'cancelled' &&
                selectedBooking.status !== 'completed' && (
                  <button
                    type="button"
                    onClick={() => onUpdateStatus(selectedBooking.orderId, 'cancelled')}
                    className="rounded border border-[#FECACA] bg-[#FEF2F2] px-3 py-1.5 text-xs font-medium text-[#B91C1C] hover:bg-[#FEE2E2]"
                  >
                    Batalkan order
                  </button>
                )}
              <button
                type="button"
                onClick={() => setSelectedOrderId(null)}
                className="rounded border border-[#DCE3E0] bg-white px-3.5 py-1.5 text-xs font-medium text-[#0F1D1B] hover:bg-[#EDF1EF]"
              >
                Tutup
              </button>
            </>
          )
        }
      >
        {selectedBooking && (
          <>
            {/* Status Override */}
            <div className="space-y-2 border-b border-[#E7ECEA] pb-4">
              <div className="flex items-center justify-between">
                <span className="text-xs font-semibold text-[#0F1D1B]">
                  Transisi status pembersihan
                </span>
                <span className="font-mono text-[11px] text-[#0F766E]">Sync real-time</span>
              </div>
              <div className="grid grid-cols-2 sm:grid-cols-4 gap-1.5">
                {(['confirmed', 'onTheWay', 'inProgress', 'completed'] as BookingStatus[]).map(
                  (st) => {
                    const active = selectedBooking.status === st;
                    return (
                      <button
                        key={st}
                        type="button"
                        onClick={() => onUpdateStatus(selectedBooking.orderId, st)}
                        className={`rounded border px-2 py-1.5 text-[11px] font-medium transition-colors ${
                          active
                            ? 'border-[#0F766E] bg-[#E6F3F1] text-[#0F766E]'
                            : 'border-[#DCE3E0] bg-[#F6F8F7] text-[#526360] hover:text-[#0F1D1B]'
                        }`}
                      >
                        {BOOKING_STATUS_META[st].shortLabel}
                      </button>
                    );
                  }
                )}
              </div>
            </div>

            {/* Warranty Claim Resolution */}
            {selectedBooking.warrantyStatus && selectedBooking.warrantyStatus !== 'none' && (
              <div className="rounded border border-[#FECACA] bg-[#FEF2F2] p-3 space-y-2.5 text-xs">
                <div className="flex items-center gap-2 font-semibold text-[#B91C1C]">
                  <AlertCircle className="h-4 w-4 shrink-0" />
                  <span>
                    {selectedBooking.warrantyStatus === 'claimed'
                      ? 'Klaim garansi kepuasan 24 jam aktif'
                      : `Status garansi: ${selectedBooking.warrantyStatus}`}
                  </span>
                </div>
                {selectedBooking.notes && (
                  <p className="text-[#7F1D1D] leading-relaxed">{selectedBooking.notes}</p>
                )}
                {selectedBooking.warrantyStatus === 'claimed' && (
                  <div className="flex items-center gap-2 pt-1">
                    <button
                      type="button"
                      onClick={() => onResolveWarranty(selectedBooking.orderId, 'reclean')}
                      className="inline-flex items-center gap-1 rounded bg-[#0F766E] px-2.5 py-1.5 text-[11px] font-semibold text-white hover:bg-[#115E59]"
                    >
                      <RotateCcw className="h-3 w-3" />
                      Jadwalkan re-clean gratis
                    </button>
                    <button
                      type="button"
                      onClick={() => onResolveWarranty(selectedBooking.orderId, 'refunded')}
                      className="rounded border border-[#FECACA] bg-white px-2.5 py-1.5 text-[11px] font-semibold text-[#B91C1C] hover:bg-[#FEE2E2]"
                    >
                      Proses refund penuh
                    </button>
                  </div>
                )}
              </div>
            )}

            {/* Cleaner Assignment */}
            <div className="space-y-2 border-b border-[#E7ECEA] pb-4">
              <div className="flex items-center justify-between">
                <span className="text-xs font-semibold text-[#0F1D1B]">Penugasan mitra</span>
                {selectedBooking.cleanerName && (
                  <span className="text-[11px] font-medium text-[#15803D]">
                    SKCK terverifikasi
                  </span>
                )}
              </div>
              <select
                value={selectedBooking.cleanerId || ''}
                onChange={(e) => {
                  if (e.target.value) onAssignCleaner(selectedBooking.orderId, e.target.value);
                }}
                className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-2 text-xs text-[#0F1D1B] focus:border-[#0F766E] focus:bg-white focus:outline-none"
              >
                <option value="">-- Pilih mitra terverifikasi --</option>
                {verifiedCleaners.map((c) => (
                  <option key={c.id} value={c.id}>
                    {c.name} ({c.rating}★ • {c.subCluster})
                  </option>
                ))}
              </select>
            </div>

            {/* Customer & Property Info */}
            <div className="space-y-2.5 border-b border-[#E7ECEA] pb-4 text-xs">
              <p className="font-semibold text-[#0F1D1B]">Detail pemesan & properti</p>
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <span className="text-[#526360] block">Pemesan</span>
                  <span className="font-semibold text-[#0F1D1B]">
                    {selectedBooking.customerName}
                  </span>
                </div>
                <div>
                  <span className="text-[#526360] block">WhatsApp</span>
                  <a
                    href={`https://wa.me/${sanitizeWhatsappNumber(selectedBooking.customerPhone)}`}
                    target="_blank"
                    rel="noreferrer"
                    className="inline-flex items-center gap-1 font-mono text-[#0F766E] hover:underline"
                  >
                    <span>{selectedBooking.customerPhone}</span>
                    <ExternalLink className="h-3 w-3" />
                  </a>
                </div>
              </div>
              <div>
                <span className="text-[#526360] block">Alamat lokasi</span>
                <p className="text-[#0F1D1B] mt-0.5 leading-relaxed">
                  {selectedBooking.address}
                </p>
              </div>
              {selectedBooking.notes && selectedBooking.warrantyStatus !== 'claimed' && (
                <div className="rounded border border-[#FDE68A] bg-[#FEF7EC] px-3 py-2 text-[#92400E]">
                  <span className="font-semibold">Catatan: </span>
                  {selectedBooking.notes}
                </div>
              )}
            </div>

            {/* Inspection Certificate & Photos */}
            <div className="space-y-2 border-b border-[#E7ECEA] pb-4 text-xs">
              <p className="font-semibold text-[#0F1D1B]">Berita acara & bukti foto</p>
              <div className="grid grid-cols-2 gap-2">
                <div className="flex items-center gap-2 rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-2">
                  <ClipboardCheck className="h-4 w-4 text-[#0F766E]" />
                  <div>
                    <div className="font-medium text-[#0F1D1B]">Inspeksi 8 poin</div>
                    <div className="text-[11px] text-[#526360]">
                      {selectedBooking.inspectionPassed ? 'Lolos 100%' : 'Menunggu selesai'}
                    </div>
                  </div>
                </div>
                <div className="flex items-center gap-2 rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-2">
                  <Camera className="h-4 w-4 text-[#0F766E]" />
                  <div>
                    <div className="font-medium text-[#0F1D1B]">Foto before-after</div>
                    <div className="text-[11px] text-[#526360]">
                      {selectedBooking.photosCount ?? 0} berkas terunggah
                    </div>
                  </div>
                </div>
              </div>
            </div>

            {/* Financial Split */}
            <div className="space-y-1.5 text-xs">
              <p className="font-semibold text-[#0F1D1B]">Rincian pembayaran Xendit</p>
              <div className="flex justify-between text-[#526360]">
                <span>Hak bersih mitra (85%)</span>
                <span className="font-mono text-[#0F1D1B]">
                  {formatRupiah(selectedBooking.totalPrice * (1 - PLATFORM_FEE_RATE))}
                </span>
              </div>
              <div className="flex justify-between text-[#526360]">
                <span>Komisi platform (15%)</span>
                <span className="font-mono text-[#0F1D1B]">
                  {formatRupiah(selectedBooking.totalPrice * PLATFORM_FEE_RATE)}
                </span>
              </div>
              {selectedBooking.discountCode && (
                <div className="flex justify-between text-[#0F766E]">
                  <span>Voucher terpakai</span>
                  <span className="font-mono font-semibold">{selectedBooking.discountCode}</span>
                </div>
              )}
              <div className="flex justify-between border-t border-[#DCE3E0] pt-2 font-bold text-[#0F1D1B] text-sm">
                <span>Total tagihan</span>
                <span className="font-mono">{formatRupiah(selectedBooking.totalPrice)}</span>
              </div>
              <div className="flex justify-between text-[11px] text-[#526360]">
                <span>
                  {selectedBooking.paymentMethod}
                  {selectedBooking.xenditRef ? ` (${selectedBooking.xenditRef})` : ''}
                </span>
                <span className="font-semibold text-[#15803D]">
                  {PAYMENT_STATUS_META[selectedBooking.paymentStatus].label}
                </span>
              </div>
            </div>

            {selectedBooking.userRating && (
              <div className="rounded border border-[#BBF7D0] bg-[#ECFDF3] p-3 text-xs space-y-1">
                <div className="flex items-center gap-1.5 font-semibold text-[#15803D]">
                  <Star className="h-3.5 w-3.5 fill-[#D97706] text-[#D97706]" />
                  <span>Penilaian pelanggan: {selectedBooking.userRating.toFixed(1)} / 5.0</span>
                </div>
                {selectedBooking.userReview && (
                  <p className="text-[#14532D]">"{selectedBooking.userReview}"</p>
                )}
              </div>
            )}
          </>
        )}
      </SlideDrawer>

      {/* Instant Manual Booking Modal */}
      {showCreateModal && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-[#0F1D1B]/40 p-4"
          onClick={() => setShowCreateModal(false)}
        >
          <div
            className="w-full max-w-md rounded-md border border-[#DCE3E0] bg-white p-5 shadow-xl space-y-4"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between border-b border-[#DCE3E0] pb-3">
              <h3 className="text-sm font-bold text-[#0F1D1B]">
                Buat order baru (WhatsApp / telepon)
              </h3>
              <button
                type="button"
                onClick={() => setShowCreateModal(false)}
                className="text-xs text-[#526360] hover:text-[#0F1D1B]"
              >
                Tutup
              </button>
            </div>

            <form onSubmit={handleCreateSubmit} className="space-y-3 text-xs">
              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">
                  Nama pelanggan
                </label>
                <input
                  type="text"
                  required
                  value={newCustName}
                  onChange={(e) => setNewCustName(e.target.value)}
                  placeholder="Contoh: Ibu Ratih Setyaningsih"
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 text-[#0F1D1B] focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>

              <div className="grid grid-cols-2 gap-2.5">
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">
                    Nomor WhatsApp
                  </label>
                  <input
                    type="text"
                    value={newCustPhone}
                    onChange={(e) => setNewCustPhone(e.target.value)}
                    placeholder="+62 812-xxxx-xxxx"
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 font-mono text-[#0F1D1B] focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Wilayah DIY</label>
                  <select
                    value={newZone}
                    onChange={(e) => setNewZone(e.target.value as DiyZone)}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 text-[#0F1D1B] focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  >
                    {DIY_ZONES.map((z) => (
                      <option key={z} value={z}>
                        {z}
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">Paket layanan</label>
                <select
                  value={newServiceTitle}
                  onChange={(e) => {
                    const title = e.target.value;
                    setNewServiceTitle(title);
                    const found = services.find((s) => s.title === title);
                    if (found) setNewPrice(found.basePrice);
                  }}
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 text-[#0F1D1B] focus:border-[#0F766E] focus:bg-white focus:outline-none"
                >
                  {services.map((s) => (
                    <option key={s.id} value={s.title}>
                      {s.title}
                    </option>
                  ))}
                </select>
              </div>

              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">
                  Alamat lengkap
                </label>
                <textarea
                  required
                  rows={2}
                  value={newAddress}
                  onChange={(e) => setNewAddress(e.target.value)}
                  placeholder="Jl. Kaliurang KM 7, Gg. Kenanga No. 12..."
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 text-[#0F1D1B] focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>

              <div className="grid grid-cols-2 gap-2.5">
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Tarif (Rp)</label>
                  <input
                    type="number"
                    min={10000}
                    value={newPrice}
                    onChange={(e) => setNewPrice(Number(e.target.value))}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 font-mono text-[#0F1D1B] focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">
                    Tugaskan mitra
                  </label>
                  <select
                    value={newCleanerId}
                    onChange={(e) => setNewCleanerId(e.target.value)}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 text-[#0F1D1B] focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  >
                    <option value="">Tetapkan nanti</option>
                    {verifiedCleaners.map((c) => (
                      <option key={c.id} value={c.id}>
                        {c.name}
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              <div className="flex justify-end gap-2 pt-3 border-t border-[#DCE3E0]">
                <button
                  type="button"
                  onClick={() => setShowCreateModal(false)}
                  className="rounded border border-[#DCE3E0] px-3 py-1.5 text-[#526360] hover:text-[#0F1D1B]"
                >
                  Batal
                </button>
                <button
                  type="submit"
                  className="inline-flex items-center gap-1.5 rounded bg-[#0F766E] hover:bg-[#115E59] px-4 py-1.5 font-semibold text-white"
                >
                  <CheckCircle2 className="h-3.5 w-3.5" />
                  Terbitkan order
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};

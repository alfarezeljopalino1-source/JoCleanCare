import React, { useMemo, useState } from 'react';
import { Check, RotateCcw, X } from 'lucide-react';
import { ActiveBooking, PayoutRequest } from '../../types/admin';
import {
  PAYMENT_STATUS_META,
  PLATFORM_FEE_RATE,
  formatCompactRupiah,
  formatRupiah,
} from '../../lib/format';
import { StatusPill } from '../common/StatusPill';
import { TelemetryStrip } from '../common/TelemetryStrip';

interface FinanceTabProps {
  bookings: ActiveBooking[];
  payouts: PayoutRequest[];
  searchQuery: string;
  onDecidePayout: (payoutId: string, decision: 'approved' | 'rejected') => void;
  onRefundBooking: (orderId: string) => void;
}

const PAYOUT_STATUS_META: Record<
  PayoutRequest['status'],
  { label: string; tone: 'amber' | 'emerald' | 'rose' }
> = {
  pending: { label: 'Menunggu Transfer', tone: 'amber' },
  approved: { label: 'Sudah Ditransfer', tone: 'emerald' },
  rejected: { label: 'Ditolak', tone: 'rose' },
};

export const FinanceTab: React.FC<FinanceTabProps> = ({
  bookings,
  payouts,
  searchQuery,
  onDecidePayout,
  onRefundBooking,
}) => {
  const [payFilter, setPayFilter] = useState<'all' | 'paid' | 'pending' | 'refunded'>('all');

  const filteredBookings = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    return bookings.filter((b) => {
      if (payFilter !== 'all' && b.paymentStatus !== payFilter) return false;
      if (!q) return true;
      return (
        b.orderId.toLowerCase().includes(q) ||
        b.customerName.toLowerCase().includes(q) ||
        (b.xenditRef?.toLowerCase().includes(q) ?? false) ||
        b.paymentMethod.toLowerCase().includes(q)
      );
    });
  }, [bookings, payFilter, searchQuery]);

  const metrics = useMemo(() => {
    const settled = bookings
      .filter((b) => b.paymentStatus === 'paid')
      .reduce((sum, b) => sum + b.totalPrice, 0);
    const commission = Math.round(settled * PLATFORM_FEE_RATE);
    const pendingPayoutTotal = payouts
      .filter((p) => p.status === 'pending')
      .reduce((sum, p) => sum + p.netAmount, 0);
    const refundedTotal = bookings
      .filter((b) => b.paymentStatus === 'refunded')
      .reduce((sum, b) => sum + b.totalPrice, 0);

    return [
      {
        label: 'Dana masuk Xendit (Settled)',
        value: formatCompactRupiah(settled),
        detail: `${bookings.filter((b) => b.paymentStatus === 'paid').length} transaksi terkonfirmasi`,
        tone: 'pine' as const,
      },
      {
        label: 'Komisi bersih platform (15%)',
        value: formatCompactRupiah(commission),
        detail: 'Margin operasional JoCleanCare',
      },
      {
        label: 'Antrean pencairan mitra',
        value: formatCompactRupiah(pendingPayoutTotal),
        detail: `${payouts.filter((p) => p.status === 'pending').length} pengajuan menunggu transfer`,
        tone: pendingPayoutTotal > 0 ? ('amber' as const) : ('default' as const),
      },
      {
        label: 'Total dana refund',
        value: formatCompactRupiah(refundedTotal),
        detail: 'Pembatalan & klaim garansi layanan',
        tone: refundedTotal > 0 ? ('rose' as const) : ('default' as const),
      },
    ];
  }, [bookings, payouts]);

  return (
    <div className="space-y-4">
      <TelemetryStrip items={metrics} />

      {/* Mitra Payout Queue */}
      <div className="border border-[#DCE3E0] bg-white rounded-md overflow-hidden">
        <div className="flex items-center justify-between border-b border-[#DCE3E0] px-4 py-3">
          <div>
            <h2 className="text-xs font-bold text-[#0F1D1B]">
              Antrean pencairan dompet mitra (Withdraw)
            </h2>
            <p className="text-[11px] text-[#526360]">
              Sinkron dengan menu Tarik Saldo di Mode Mitra Cleaner (biaya transfer Rp 0)
            </p>
          </div>
        </div>

        <div className="overflow-x-auto">
          <table className="w-full border-collapse text-left text-xs">
            <thead>
              <tr className="border-b border-[#DCE3E0] bg-[#F6F8F7] text-[11px] font-semibold text-[#526360]">
                <th className="py-2.5 px-3.5">ID pengajuan</th>
                <th className="py-2.5 px-3.5">Mitra & rekening tujuan</th>
                <th className="py-2.5 px-3.5 text-right">Saldo kotor</th>
                <th className="py-2.5 px-3.5 text-right">Potongan (15%)</th>
                <th className="py-2.5 px-3.5 text-right">Transfer bersih</th>
                <th className="py-2.5 px-3.5">Status</th>
                <th className="py-2.5 px-3.5 text-right">Persetujuan</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#E7ECEA]">
              {payouts.map((p) => {
                const statusMeta = PAYOUT_STATUS_META[p.status];
                const feeAmount = p.grossAmount - p.netAmount;
                return (
                  <tr key={p.id} className="hover:bg-[#F6F8F7]/80">
                    <td className="py-3 px-3.5 whitespace-nowrap">
                      <div className="font-mono font-semibold text-[#0F766E]">{p.id}</div>
                      <div className="text-[11px] text-[#526360]">{p.requestedAt}</div>
                    </td>
                    <td className="py-3 px-3.5">
                      <div className="font-semibold text-[#0F1D1B]">{p.cleanerName}</div>
                      <div className="font-mono text-[11px] text-[#526360]">{p.destination}</div>
                    </td>
                    <td className="py-3 px-3.5 text-right font-mono text-[#526360]">
                      {formatRupiah(p.grossAmount)}
                    </td>
                    <td className="py-3 px-3.5 text-right font-mono text-[#B45309]">
                      -{formatRupiah(feeAmount)}
                    </td>
                    <td className="py-3 px-3.5 text-right font-mono font-bold text-[#0F1D1B]">
                      {formatRupiah(p.netAmount)}
                    </td>
                    <td className="py-3 px-3.5 whitespace-nowrap">
                      <StatusPill label={statusMeta.label} tone={statusMeta.tone} />
                    </td>
                    <td className="py-3 px-3.5 text-right whitespace-nowrap">
                      {p.status === 'pending' ? (
                        <div className="inline-flex items-center gap-1.5">
                          <button
                            type="button"
                            onClick={() => onDecidePayout(p.id, 'approved')}
                            className="inline-flex items-center gap-1 rounded bg-[#0F766E] hover:bg-[#115E59] px-2.5 py-1 text-[11px] font-semibold text-white"
                          >
                            <Check className="h-3 w-3" />
                            Setujui transfer
                          </button>
                          <button
                            type="button"
                            onClick={() => onDecidePayout(p.id, 'rejected')}
                            aria-label={`Tolak pencairan ${p.id}`}
                            className="rounded border border-[#FECACA] bg-[#FEF2F2] p-1 text-[#B91C1C] hover:bg-[#FEE2E2]"
                          >
                            <X className="h-3.5 w-3.5" />
                          </button>
                        </div>
                      ) : (
                        <span className="text-[11px] text-[#526360]">Selesai diproses</span>
                      )}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      </div>

      {/* Xendit Transactions Ledger */}
      <div className="border border-[#DCE3E0] bg-white rounded-md overflow-hidden">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 border-b border-[#DCE3E0] px-4 py-3">
          <div>
            <h2 className="text-xs font-bold text-[#0F1D1B]">
              Buku besar transaksi pembayaran (Xendit & Tunai)
            </h2>
            <p className="text-[11px] text-[#526360]">
              QRIS, BCA Virtual Account, Mandiri Virtual Account, dan GoPay
            </p>
          </div>
          <div className="flex items-center gap-1.5">
            {(
              [
                { id: 'all', label: 'Semua' },
                { id: 'paid', label: 'Lunas' },
                { id: 'pending', label: 'Menunggu' },
                { id: 'refunded', label: 'Refunded' },
              ] as const
            ).map((f) => (
              <button
                key={f.id}
                type="button"
                onClick={() => setPayFilter(f.id)}
                className={`rounded border px-2.5 py-1 text-[11px] font-medium ${
                  payFilter === f.id
                    ? 'border-[#0F766E] bg-[#E6F3F1] text-[#0F766E]'
                    : 'border-transparent bg-[#F6F8F7] text-[#526360] hover:text-[#0F1D1B]'
                }`}
              >
                {f.label}
              </button>
            ))}
          </div>
        </div>

        <div className="overflow-x-auto">
          <table className="w-full border-collapse text-left text-xs">
            <thead>
              <tr className="border-b border-[#DCE3E0] bg-[#F6F8F7] text-[11px] font-semibold text-[#526360]">
                <th className="py-2.5 px-3.5">Referensi Xendit / Order</th>
                <th className="py-2.5 px-3.5">Pelanggan</th>
                <th className="py-2.5 px-3.5">Kanal pembayaran</th>
                <th className="py-2.5 px-3.5 text-right">Nominal</th>
                <th className="py-2.5 px-3.5 text-right">Komisi (15%)</th>
                <th className="py-2.5 px-3.5">Status</th>
                <th className="py-2.5 px-3.5 text-right">Aksi</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#E7ECEA]">
              {filteredBookings.map((b) => {
                const payMeta = PAYMENT_STATUS_META[b.paymentStatus];
                return (
                  <tr key={b.orderId} className="hover:bg-[#F6F8F7]/80">
                    <td className="py-3 px-3.5 whitespace-nowrap">
                      <div className="font-mono font-semibold text-[#0F1D1B]">
                        {b.xenditRef || 'TUNAI-MANUAL'}
                      </div>
                      <div className="font-mono text-[11px] text-[#0F766E]">{b.orderId}</div>
                    </td>
                    <td className="py-3 px-3.5">
                      <div className="font-medium text-[#0F1D1B]">{b.customerName}</div>
                      <div className="text-[11px] text-[#526360]">{b.createdAt}</div>
                    </td>
                    <td className="py-3 px-3.5 text-[#0F1D1B]">{b.paymentMethod}</td>
                    <td className="py-3 px-3.5 text-right font-mono font-semibold text-[#0F1D1B]">
                      {formatRupiah(b.totalPrice)}
                    </td>
                    <td className="py-3 px-3.5 text-right font-mono text-[#0F766E]">
                      {b.paymentStatus === 'refunded'
                        ? formatRupiah(0)
                        : formatRupiah(b.totalPrice * PLATFORM_FEE_RATE)}
                    </td>
                    <td className="py-3 px-3.5 whitespace-nowrap">
                      <StatusPill label={payMeta.label} tone={payMeta.tone} />
                    </td>
                    <td className="py-3 px-3.5 text-right whitespace-nowrap">
                      {b.paymentStatus === 'paid' ? (
                        <button
                          type="button"
                          onClick={() => onRefundBooking(b.orderId)}
                          className="inline-flex items-center gap-1 rounded border border-[#FECACA] bg-white px-2 py-1 text-[11px] font-medium text-[#B91C1C] hover:bg-[#FEF2F2]"
                        >
                          <RotateCcw className="h-3 w-3" />
                          Refund
                        </button>
                      ) : (
                        <span className="text-[11px] text-[#526360]">—</span>
                      )}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
};

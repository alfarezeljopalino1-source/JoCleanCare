import React, { useMemo, useState } from 'react';
import { CheckCircle2, MessageSquare, Send, Tag } from 'lucide-react';
import { CustomerAccount, PromoVoucher, SupportTicket } from '../../types/admin';
import { formatCompactRupiah, formatRupiah } from '../../lib/format';
import { StatusPill } from '../common/StatusPill';
import { TelemetryStrip } from '../common/TelemetryStrip';

interface CustomersTabProps {
  customers: CustomerAccount[];
  tickets: SupportTicket[];
  vouchers?: PromoVoucher[];
  searchQuery: string;
  onToggleCustomerStatus: (uid: string) => void;
  onReplyTicket: (ticketId: string, reply: string, resolve: boolean) => void;
  onGrantDiscount?: (voucher: PromoVoucher) => void;
}

export const CustomersTab: React.FC<CustomersTabProps> = ({
  customers,
  tickets,
  vouchers = [],
  searchQuery,
  onToggleCustomerStatus,
  onReplyTicket,
  onGrantDiscount,
}) => {
  const [segmentFilter, setSegmentFilter] = useState<string>('all');
  const [replyDrafts, setReplyDrafts] = useState<Record<string, string>>({});
  const [discountTarget, setDiscountTarget] = useState<CustomerAccount | null>(null);
  const [dCode, setDCode] = useState('');
  const [dTitle, setDTitle] = useState('');
  const [dType, setDType] = useState<'percentage' | 'fixed'>('percentage');
  const [dVal, setDVal] = useState(20);
  const [dMinOrder, setDMinOrder] = useState(50000);
  const [dLimit, setDLimit] = useState(1);
  const [dExpires, setDExpires] = useState('2026-12-31');

  const openDiscountModal = (customer: CustomerAccount) => {
    const first = customer.fullName.trim().split(/\s+/)[0].replace(/[^A-Za-z0-9]/g, '').toUpperCase() || 'JOC';
    const rand = Math.floor(100 + Math.random() * 899);
    setDiscountTarget(customer);
    setDCode(`VIP-${first.slice(0, 5)}${rand}`);
    setDTitle(`Diskon Khusus ${customer.fullName.split(' ')[0]}`);
    setDType('percentage');
    setDVal(20);
    setDMinOrder(50000);
    setDLimit(1);
    setDExpires('2026-12-31');
  };

  const handleGrantSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!discountTarget || !onGrantDiscount) return;
    const cleanCode = dCode.trim().toUpperCase().replace(/\s+/g, '');
    if (!cleanCode) return;
    onGrantDiscount({
      id: `vouch-${Date.now().toString().slice(-4)}`,
      code: cleanCode,
      title: dTitle.trim() || `Diskon Khusus ${discountTarget.fullName}`,
      discountType: dType,
      discountValue: Number(dVal) || 10,
      minOrder: Number(dMinOrder) || 0,
      usageCount: 0,
      usageLimit: Number(dLimit) || 1,
      isActive: true,
      expiresAt: dExpires,
      targetSegment: `Khusus: ${discountTarget.fullName}`,
      targetCustomerEmail: discountTarget.email.trim().toLowerCase(),
    });
    setDiscountTarget(null);
  };

  const filteredCustomers = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    return customers.filter((c) => {
      if (segmentFilter !== 'all' && c.segment !== segmentFilter) return false;
      if (!q) return true;
      return (
        c.fullName.toLowerCase().includes(q) ||
        c.email.toLowerCase().includes(q) ||
        c.cityArea.toLowerCase().includes(q)
      );
    });
  }, [customers, segmentFilter, searchQuery]);

  const filteredTickets = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    if (!q) return tickets;
    return tickets.filter(
      (t) =>
        t.id.toLowerCase().includes(q) ||
        t.customerName.toLowerCase().includes(q) ||
        t.topic.toLowerCase().includes(q)
    );
  }, [tickets, searchQuery]);

  const metrics = useMemo(() => {
    const totalOrdersCount = customers.reduce((sum, c) => sum + c.totalOrders, 0);
    const openTickets = tickets.filter((t) => t.status !== 'resolved').length;
    const totalLtv = customers.reduce((sum, c) => sum + c.totalSpent, 0);

    return [
      {
        label: 'Akun pelanggan terdata',
        value: String(customers.length),
        detail: `${customers.filter((c) => c.segment === 'Mahasiswa Kos').length} segmen mahasiswa kos`,
        tone: 'pine' as const,
      },
      {
        label: 'Rata-rata belanja (LTV)',
        value: formatCompactRupiah(totalLtv / Math.max(customers.length, 1)),
        detail: 'Akumulasi nilai order per akun',
      },
      {
        label: 'Total order pelanggan',
        value: totalOrdersCount.toLocaleString('id-ID'),
        detail: 'Transaksi order tercatat di seluruh akun',
      },
      {
        label: 'Tiket chat terbuka',
        value: String(openTickets),
        detail: openTickets > 0 ? 'Menunggu balasan atau penyelesaian CS' : 'Semua tiket selesai',
        tone: openTickets > 0 ? ('amber' as const) : ('default' as const),
      },
    ];
  }, [customers, tickets]);

  return (
    <div className="space-y-4">
      <TelemetryStrip items={metrics} />

      <div className="grid grid-cols-1 xl:grid-cols-12 gap-4 items-start">
        {/* Customer Directory */}
        <div className="xl:col-span-7 border border-[#DCE3E0] bg-white rounded-md overflow-hidden">
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 border-b border-[#DCE3E0] px-4 py-3">
            <div>
              <h2 className="text-xs font-bold text-[#0F1D1B]">Direktori akun pelanggan</h2>
              <p className="text-[11px] text-[#526360]">
                Sinkron dengan pendaftaran Customer & riwayat order
              </p>
            </div>
            <select
              value={segmentFilter}
              onChange={(e) => setSegmentFilter(e.target.value)}
              aria-label="Filter segmen pelanggan"
              className="rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1 text-xs text-[#0F1D1B]"
            >
              <option value="all">Semua segmen</option>
              <option value="Pelanggan">Pelanggan</option>
              <option value="Mahasiswa Kos">Mahasiswa Kos</option>
              <option value="Rumah Tangga">Rumah Tangga</option>
              <option value="Juragan Kos B2B">Juragan Kos B2B</option>
            </select>
          </div>

          <div className="overflow-x-auto">
            <table className="w-full border-collapse text-left text-xs">
              <thead>
                <tr className="border-b border-[#DCE3E0] bg-[#F6F8F7] text-[11px] font-semibold text-[#526360]">
                  <th className="py-2.5 px-3.5">Pelanggan</th>
                  <th className="py-2.5 px-3.5">Segmen & area</th>
                  <th className="py-2.5 px-3.5 text-right">Order terakhir</th>
                  <th className="py-2.5 px-3.5 text-right">Total belanja</th>
                  <th className="py-2.5 px-3.5 text-right">Status</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#E7ECEA]">
                {filteredCustomers.map((c) => {
                  const personalCouponCount = vouchers.filter(
                    (v) =>
                      v.isActive &&
                      v.usageCount < v.usageLimit &&
                      v.targetCustomerEmail?.toLowerCase() === c.email.toLowerCase()
                  ).length;
                  return (
                  <tr key={c.uid} className="hover:bg-[#F6F8F7]/80">
                    <td className="py-3 px-3.5">
                      <div className="flex items-center gap-1.5">
                        <span className="font-semibold text-[#0F1D1B]">{c.fullName}</span>
                        {personalCouponCount > 0 && (
                          <span className="rounded border border-[#BEE3DD] bg-[#E6F3F1] px-1.5 py-0.5 text-[10px] font-semibold text-[#0F766E]">
                            {personalCouponCount} kupon
                          </span>
                        )}
                      </div>
                      <div className="font-mono text-[11px] text-[#526360]">{c.email}</div>
                    </td>
                    <td className="py-3 px-3.5">
                      <div className="font-medium text-[#0F1D1B]">{c.segment}</div>
                      <div className="text-[11px] text-[#526360]">{c.cityArea}</div>
                    </td>
                    <td className="py-3 px-3.5 text-right whitespace-nowrap">
                      <div className="font-mono font-semibold text-[#0F766E]">
                        {c.totalOrders} order
                      </div>
                      <div className="text-[11px] text-[#526360]">{c.lastOrderAt}</div>
                    </td>
                    <td className="py-3 px-3.5 text-right whitespace-nowrap">
                      <div className="font-mono font-semibold text-[#0F1D1B]">
                        {formatRupiah(c.totalSpent)}
                      </div>
                      <div className="text-[11px] text-[#526360]">{c.totalOrders} order</div>
                    </td>
                    <td className="py-3 px-3.5 text-right whitespace-nowrap">
                      <div className="inline-flex items-center gap-1.5">
                        {onGrantDiscount && (
                          <button
                            type="button"
                            onClick={() => openDiscountModal(c)}
                            className="inline-flex items-center gap-1 rounded border border-[#BEE3DD] bg-[#E6F3F1] px-2 py-0.5 text-[11px] font-semibold text-[#0F766E] hover:bg-[#D5ECE8]"
                          >
                            <Tag className="h-3 w-3" />
                            Beri Diskon
                          </button>
                        )}
                        <button
                          type="button"
                          onClick={() => onToggleCustomerStatus(c.uid)}
                          className={`rounded border px-2 py-0.5 text-[11px] font-medium ${
                            c.accountStatus === 'active'
                              ? 'border-[#BBF7D0] bg-[#ECFDF3] text-[#15803D]'
                              : 'border-[#FECACA] bg-[#FEF2F2] text-[#B91C1C]'
                          }`}
                        >
                          {c.accountStatus === 'active' ? 'Aktif' : 'Dibatasi'}
                        </button>
                      </div>
                    </td>
                  </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        </div>

        {/* Live Chat & Support Tickets */}
        <div className="xl:col-span-5 border border-[#DCE3E0] bg-white rounded-md overflow-hidden">
          <div className="flex items-center justify-between border-b border-[#DCE3E0] px-4 py-3">
            <div className="flex items-center gap-2">
              <MessageSquare className="h-4 w-4 text-[#0F766E]" />
              <div>
                <h2 className="text-xs font-bold text-[#0F1D1B]">Inbox bantuan & sengketa</h2>
                <p className="text-[11px] text-[#526360]">
                  Terhubung ke notifikasi chat di aplikasi customer
                </p>
              </div>
            </div>
          </div>

          <div className="divide-y divide-[#E7ECEA]">
            {filteredTickets.map((t) => (
              <div key={t.id} className="p-4 space-y-2.5 text-xs">
                <div className="flex items-start justify-between gap-2">
                  <div>
                    <div className="flex items-center gap-2">
                      <span className="font-mono font-semibold text-[#0F766E]">{t.id}</span>
                      {t.orderId && (
                        <span className="font-mono text-[11px] text-[#526360]">
                          ({t.orderId})
                        </span>
                      )}
                    </div>
                    <p className="font-semibold text-[#0F1D1B] mt-0.5">{t.topic}</p>
                    <p className="text-[11px] text-[#526360]">
                      {t.customerName} • {t.updatedAt}
                    </p>
                  </div>
                  <StatusPill
                    label={
                      t.status === 'resolved'
                        ? 'Selesai'
                        : t.status === 'replied'
                        ? 'Dibalas'
                        : 'Perlu Respon'
                    }
                    tone={
                      t.status === 'resolved'
                        ? 'emerald'
                        : t.status === 'replied'
                        ? 'sky'
                        : 'rose'
                    }
                  />
                </div>

                <div className="rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-2 text-[#0F1D1B] leading-relaxed">
                  "{t.lastMessage}"
                </div>

                {t.adminReply && (
                  <div className="rounded border border-[#BEE3DD] bg-[#E6F3F1] px-3 py-2 text-[#0F766E]">
                    <span className="font-semibold">Balasan admin: </span>
                    {t.adminReply}
                  </div>
                )}

                {t.status !== 'resolved' && (
                  <div className="flex items-center gap-2 pt-1">
                    <input
                      type="text"
                      value={replyDrafts[t.id] || ''}
                      onChange={(e) =>
                        setReplyDrafts((prev) => ({ ...prev, [t.id]: e.target.value }))
                      }
                      placeholder="Tulis balasan cepat ke pelanggan..."
                      className="flex-1 rounded border border-[#DCE3E0] bg-white px-2.5 py-1.5 text-xs text-[#0F1D1B] focus:border-[#0F766E] focus:outline-none"
                    />
                    <button
                      type="button"
                      onClick={() => {
                        const text = (replyDrafts[t.id] || '').trim();
                        if (!text) return;
                        onReplyTicket(t.id, text, false);
                        setReplyDrafts((prev) => ({ ...prev, [t.id]: '' }));
                      }}
                      className="inline-flex items-center gap-1 rounded bg-[#0F766E] hover:bg-[#115E59] px-2.5 py-1.5 text-[11px] font-semibold text-white"
                    >
                      <Send className="h-3 w-3" />
                      Kirim
                    </button>
                    <button
                      type="button"
                      onClick={() =>
                        onReplyTicket(
                          t.id,
                          replyDrafts[t.id]?.trim() || 'Kasus diselesaikan oleh tim admin.',
                          true
                        )
                      }
                      className="inline-flex items-center gap-1 rounded border border-[#DCE3E0] bg-white px-2.5 py-1.5 text-[11px] font-medium text-[#0F1D1B] hover:bg-[#F6F8F7]"
                    >
                      <CheckCircle2 className="h-3 w-3 text-[#15803D]" />
                      Selesaikan
                    </button>
                  </div>
                )}
              </div>
            ))}
          </div>
        </div>
      </div>

      {discountTarget && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-[#0F1D1B]/40 p-4"
          onClick={() => setDiscountTarget(null)}
        >
          <div
            className="w-full max-w-md rounded-md border border-[#DCE3E0] bg-white p-5 shadow-xl space-y-4"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between border-b border-[#DCE3E0] pb-3">
              <div>
                <h3 className="text-sm font-bold text-[#0F1D1B]">
                  Beri Diskon Khusus Pelanggan
                </h3>
                <p className="text-[11px] text-[#526360]">
                  {discountTarget.fullName} ({discountTarget.email})
                </p>
              </div>
              <button
                type="button"
                onClick={() => setDiscountTarget(null)}
                className="text-xs text-[#526360]"
              >
                Tutup
              </button>
            </div>

            <form onSubmit={handleGrantSubmit} className="space-y-3 text-xs">
              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">
                  Kode kupon personal
                </label>
                <input
                  type="text"
                  required
                  value={dCode}
                  onChange={(e) => setDCode(e.target.value.toUpperCase())}
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 font-mono font-bold uppercase"
                />
              </div>

              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">
                  Judul promo
                </label>
                <input
                  type="text"
                  required
                  value={dTitle}
                  onChange={(e) => setDTitle(e.target.value)}
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5"
                />
              </div>

              <div className="grid grid-cols-3 gap-2">
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Tipe</label>
                  <select
                    value={dType}
                    onChange={(e) =>
                      setDType(e.target.value as 'percentage' | 'fixed')
                    }
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2 py-1.5"
                  >
                    <option value="percentage">Persen (%)</option>
                    <option value="fixed">Nominal (Rp)</option>
                  </select>
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Nilai</label>
                  <input
                    type="number"
                    min={1}
                    value={dVal}
                    onChange={(e) => setDVal(Number(e.target.value))}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2 py-1.5 font-mono"
                  />
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">
                    Min. order
                  </label>
                  <input
                    type="number"
                    min={0}
                    step={5000}
                    value={dMinOrder}
                    onChange={(e) => setDMinOrder(Number(e.target.value))}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2 py-1.5 font-mono"
                  />
                </div>
              </div>

              <div className="grid grid-cols-2 gap-2">
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">
                    Kuota pakai
                  </label>
                  <input
                    type="number"
                    min={1}
                    value={dLimit}
                    onChange={(e) => setDLimit(Number(e.target.value))}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 font-mono"
                  />
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">
                    Berlaku s/d
                  </label>
                  <input
                    type="date"
                    value={dExpires}
                    onChange={(e) => setDExpires(e.target.value)}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 font-mono"
                  />
                </div>
              </div>

              <div className="flex justify-end gap-2 pt-3 border-t border-[#DCE3E0]">
                <button
                  type="button"
                  onClick={() => setDiscountTarget(null)}
                  className="rounded border border-[#DCE3E0] px-3 py-1.5 text-[#526360]"
                >
                  Batal
                </button>
                <button
                  type="submit"
                  className="rounded bg-[#0F766E] hover:bg-[#115E59] px-4 py-1.5 font-semibold text-white"
                >
                  Kirim Diskon
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};

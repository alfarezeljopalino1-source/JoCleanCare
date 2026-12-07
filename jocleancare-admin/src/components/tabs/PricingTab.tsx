import React, { useState } from 'react';
import { Check, CloudRain, Coins, Pencil, Plus } from 'lucide-react';
import {
  AqiBannerConfig,
  PromoVoucher,
  RewardCatalogItem,
  ServicePricing,
} from '../../types/admin';
import { formatRupiah } from '../../lib/format';
import { StatusPill } from '../common/StatusPill';

interface PricingTabProps {
  services: ServicePricing[];
  vouchers: PromoVoucher[];
  rewards: RewardCatalogItem[];
  aqiConfig: AqiBannerConfig;
  searchQuery: string;
  onUpdateService: (id: string, basePrice: number, isActive: boolean) => void;
  onCreateService?: (service: Omit<ServicePricing, 'id' | 'isActive'>) => void;
  onToggleVoucher: (id: string) => void;
  onCreateVoucher: (voucher: PromoVoucher) => void;
  onToggleReward: (id: string) => void;
  onUpdateAqiConfig: (next: AqiBannerConfig) => void;
}

export const PricingTab: React.FC<PricingTabProps> = ({
  services,
  vouchers,
  rewards,
  aqiConfig,
  searchQuery,
  onUpdateService,
  onCreateService,
  onToggleVoucher,
  onCreateVoucher,
  onToggleReward,
  onUpdateAqiConfig,
}) => {
  const [editingServiceId, setEditingServiceId] = useState<string | null>(null);
  const [draftPrice, setDraftPrice] = useState<number>(0);
  const [showVoucherModal, setShowVoucherModal] = useState(false);
  const [showServiceModal, setShowServiceModal] = useState(false);

  const [sTitle, setSTitle] = useState('');
  const [sCategory, setSCategory] = useState('Harian / Rutin');
  const [sPrice, setSPrice] = useState(50000);
  const [sUnit, setSUnit] = useState('per paket');
  const [sHours, setSHours] = useState(2);

  const [vCode, setVCode] = useState('');
  const [vTitle, setVTitle] = useState('');
  const [vType, setVType] = useState<'percentage' | 'fixed'>('percentage');
  const [vVal, setVVal] = useState(20);
  const [vMinOrder, setVMinOrder] = useState(80000);
  const [vLimit, setVLimit] = useState(200);
  const [vExpires, setVExpires] = useState('2026-12-31');
  const [vSegment, setVSegment] = useState('Semua Pengguna');
  const [vTargetEmail, setVTargetEmail] = useState('');

  const [aqiDraft, setAqiDraft] = useState<AqiBannerConfig>(aqiConfig);

  const q = searchQuery.trim().toLowerCase();
  const visibleServices = services.filter(
    (s) => !q || s.title.toLowerCase().includes(q) || s.category.toLowerCase().includes(q)
  );
  const visibleVouchers = vouchers.filter(
    (v) =>
      !q ||
      v.code.toLowerCase().includes(q) ||
      v.title.toLowerCase().includes(q) ||
      v.targetSegment.toLowerCase().includes(q)
  );

  const handleVoucherSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const cleanCode = vCode.trim().toUpperCase().replace(/\s+/g, '');
    if (!cleanCode) return;

    onCreateVoucher({
      id: `vouch-${Date.now().toString().slice(-4)}`,
      code: cleanCode,
      title: vTitle.trim() || `Promo ${cleanCode}`,
      discountType: vType,
      discountValue: Number(vVal) || 10,
      minOrder: Number(vMinOrder) || 0,
      usageCount: 0,
      usageLimit: Number(vLimit) || 100,
      isActive: true,
      expiresAt: vExpires,
      targetSegment:
        vTargetEmail.trim().length > 0 && vSegment.trim() === ''
          ? 'Khusus Pelanggan'
          : vSegment.trim() || 'Semua Pengguna',
      targetCustomerEmail: vTargetEmail.trim().toLowerCase() || undefined,
    });

    setShowVoucherModal(false);
    setVCode('');
    setVTitle('');
    setVTargetEmail('');
  };

  return (
    <div className="space-y-4">
      {/* Vouchers Ledger */}
      <div className="border border-[#DCE3E0] bg-white rounded-md overflow-hidden">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 border-b border-[#DCE3E0] px-4 py-3">
          <div>
            <h2 className="text-xs font-bold text-[#0F1D1B]">
              Kode promo terpusat (Flutter + Web)
            </h2>
            <p className="text-[11px] text-[#526360]">
              Menyatukan kode aplikasi customer (JOCLEANKOS, FIRSTCLEAN, HEMATAC) dan kampanye admin
            </p>
          </div>
          <button
            type="button"
            onClick={() => setShowVoucherModal(true)}
            className="inline-flex items-center gap-1.5 rounded bg-[#0F766E] hover:bg-[#115E59] px-3 py-1.5 text-xs font-semibold text-white"
          >
            <Plus className="h-3.5 w-3.5" />
            <span>Buat kupon baru</span>
          </button>
        </div>

        <div className="overflow-x-auto">
          <table className="w-full border-collapse text-left text-xs">
            <thead>
              <tr className="border-b border-[#DCE3E0] bg-[#F6F8F7] text-[11px] font-semibold text-[#526360]">
                <th className="py-2.5 px-3.5">Kode</th>
                <th className="py-2.5 px-3.5">Deskripsi & segmen</th>
                <th className="py-2.5 px-3.5 text-right">Nilai diskon</th>
                <th className="py-2.5 px-3.5 text-right">Min. transaksi</th>
                <th className="py-2.5 px-3.5">Kuota terpakai</th>
                <th className="py-2.5 px-3.5">Berlaku hingga</th>
                <th className="py-2.5 px-3.5 text-right">Status</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#E7ECEA]">
              {visibleVouchers.map((v) => {
                const pct = Math.min(100, Math.round((v.usageCount / Math.max(v.usageLimit, 1)) * 100));
                return (
                  <tr key={v.id} className="hover:bg-[#F6F8F7]/80">
                    <td className="py-3 px-3.5 whitespace-nowrap">
                      <span className="rounded border border-[#BEE3DD] bg-[#E6F3F1] px-2 py-0.5 font-mono font-bold text-[#0F766E]">
                        {v.code}
                      </span>
                    </td>
                    <td className="py-3 px-3.5">
                      <div className="font-semibold text-[#0F1D1B]">{v.title}</div>
                      <div className="text-[11px] text-[#526360]">
                        {v.targetCustomerEmail
                          ? `Khusus ${v.targetCustomerEmail}`
                          : v.targetSegment}
                      </div>
                    </td>
                    <td className="py-3 px-3.5 text-right font-mono font-semibold text-[#0F1D1B] whitespace-nowrap">
                      {v.discountType === 'percentage'
                        ? `${v.discountValue}%`
                        : formatRupiah(v.discountValue)}
                    </td>
                    <td className="py-3 px-3.5 text-right font-mono text-[#526360] whitespace-nowrap">
                      {formatRupiah(v.minOrder)}
                    </td>
                    <td className="py-3 px-3.5 min-w-[140px]">
                      <div className="flex justify-between text-[11px] font-mono text-[#526360] mb-1">
                        <span>
                          {v.usageCount} / {v.usageLimit}
                        </span>
                        <span>{pct}%</span>
                      </div>
                      <div className="h-1.5 w-full rounded-full bg-[#EDF1EF] overflow-hidden">
                        <div
                          className="h-full bg-[#0F766E]"
                          style={{ width: `${pct}%` }}
                        />
                      </div>
                    </td>
                    <td className="py-3 px-3.5 font-mono text-[11px] text-[#526360] whitespace-nowrap">
                      {v.expiresAt}
                    </td>
                    <td className="py-3 px-3.5 text-right whitespace-nowrap">
                      <button
                        type="button"
                        onClick={() => onToggleVoucher(v.id)}
                        className="focus-visible:outline-none"
                      >
                        <StatusPill
                          label={v.isActive ? 'Aktif' : 'Nonaktif'}
                          tone={v.isActive ? 'emerald' : 'neutral'}
                        />
                      </button>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      </div>

      {/* Base Services Pricing */}
      <div className="border border-[#DCE3E0] bg-white rounded-md overflow-hidden">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 border-b border-[#DCE3E0] px-4 py-3">
          <div>
            <h2 className="text-xs font-bold text-[#0F1D1B]">Katalog tarif pokok layanan</h2>
            <p className="text-[11px] text-[#526360]">
              Klik ubah tarif atau tambah layanan baru untuk langsung tayang di aplikasi Customer (:8080)
            </p>
          </div>
          {onCreateService && (
            <button
              type="button"
              onClick={() => setShowServiceModal(true)}
              className="inline-flex items-center gap-1.5 rounded bg-[#0F766E] hover:bg-[#115E59] px-3 py-1.5 text-xs font-semibold text-white"
            >
              <Plus className="h-3.5 w-3.5" />
              <span>Tambah layanan</span>
            </button>
          )}
        </div>

        <div className="overflow-x-auto">
          <table className="w-full border-collapse text-left text-xs">
            <thead>
              <tr className="border-b border-[#DCE3E0] bg-[#F6F8F7] text-[11px] font-semibold text-[#526360]">
                <th className="py-2.5 px-3.5">Layanan</th>
                <th className="py-2.5 px-3.5">Kategori & estimasi</th>
                <th className="py-2.5 px-3.5 text-right">Tarif pokok</th>
                <th className="py-2.5 px-3.5">Status</th>
                <th className="py-2.5 px-3.5 text-right">Ubah</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#E7ECEA]">
              {visibleServices.map((s) => {
                const isEditing = editingServiceId === s.id;
                return (
                  <tr key={s.id} className="hover:bg-[#F6F8F7]/80">
                    <td className="py-3 px-3.5 font-semibold text-[#0F1D1B]">{s.title}</td>
                    <td className="py-3 px-3.5 text-[#526360]">
                      {s.category} • ~{s.estimatedHours} jam
                    </td>
                    <td className="py-3 px-3.5 text-right whitespace-nowrap">
                      {isEditing ? (
                        <div className="inline-flex items-center gap-1.5">
                          <input
                            type="number"
                            min={10000}
                            step={5000}
                            value={draftPrice}
                            onChange={(e) => setDraftPrice(Number(e.target.value))}
                            className="w-28 rounded border border-[#0F766E] bg-white px-2 py-1 text-right font-mono text-xs focus:outline-none"
                          />
                          <button
                            type="button"
                            onClick={() => {
                              onUpdateService(s.id, draftPrice, s.isActive);
                              setEditingServiceId(null);
                            }}
                            aria-label="Simpan tarif"
                            className="rounded bg-[#0F766E] p-1 text-white"
                          >
                            <Check className="h-3.5 w-3.5" />
                          </button>
                        </div>
                      ) : (
                        <span className="font-mono font-semibold text-[#0F1D1B]">
                          {formatRupiah(s.basePrice)}{' '}
                          <span className="text-[11px] font-normal text-[#526360]">
                            /{s.priceUnit}
                          </span>
                        </span>
                      )}
                    </td>
                    <td className="py-3 px-3.5">
                      <button
                        type="button"
                        onClick={() => onUpdateService(s.id, s.basePrice, !s.isActive)}
                      >
                        <StatusPill
                          label={s.isActive ? 'Tersedia' : 'Disembunyikan'}
                          tone={s.isActive ? 'emerald' : 'neutral'}
                        />
                      </button>
                    </td>
                    <td className="py-3 px-3.5 text-right">
                      <button
                        type="button"
                        onClick={() => {
                          setEditingServiceId(s.id);
                          setDraftPrice(s.basePrice);
                        }}
                        className="inline-flex items-center gap-1 rounded border border-[#DCE3E0] bg-white px-2 py-1 text-[11px] font-medium text-[#0F1D1B] hover:bg-[#F6F8F7]"
                      >
                        <Pencil className="h-3 w-3" />
                        Ubah
                      </button>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      </div>

      {/* Bottom Split: JoCoins Rewards & Sleman AQI Campaign */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        <div className="border border-[#DCE3E0] bg-white rounded-md overflow-hidden">
          <div className="flex items-center gap-2 border-b border-[#DCE3E0] px-4 py-3">
            <Coins className="h-4 w-4 text-[#0F766E]" />
            <div>
              <h3 className="text-xs font-bold text-[#0F1D1B]">Katalog reward JoCoins</h3>
              <p className="text-[11px] text-[#526360]">
                Terhubung ke lembar Clean Streak Rewards di aplikasi customer
              </p>
            </div>
          </div>
          <div className="divide-y divide-[#E7ECEA]">
            {rewards.map((r) => (
              <div
                key={r.id}
                className="flex items-center justify-between gap-3 px-4 py-3 text-xs"
              >
                <div className="min-w-0">
                  <div className="font-semibold text-[#0F1D1B] truncate">{r.title}</div>
                  <div className="text-[11px] text-[#526360]">
                    {r.category} • Ditukar {r.redeemedCount}x
                  </div>
                </div>
                <div className="flex items-center gap-2.5 shrink-0">
                  <span className="font-mono font-semibold text-[#0F766E]">
                    {r.coinCost.toLocaleString('id-ID')} koin
                  </span>
                  <button type="button" onClick={() => onToggleReward(r.id)}>
                    <StatusPill
                      label={r.isActive ? 'Aktif' : 'Pause'}
                      tone={r.isActive ? 'emerald' : 'neutral'}
                    />
                  </button>
                </div>
              </div>
            ))}
          </div>
        </div>

        <div className="border border-[#DCE3E0] bg-white rounded-md overflow-hidden">
          <div className="flex items-center justify-between border-b border-[#DCE3E0] px-4 py-3">
            <div className="flex items-center gap-2">
              <CloudRain className="h-4 w-4 text-[#0F766E]" />
              <div>
                <h3 className="text-xs font-bold text-[#0F1D1B]">
                  Kontrol banner cuaca & AQI Sleman
                </h3>
                <p className="text-[11px] text-[#526360]">
                  Mengatur rekomendasi kontekstual pada beranda customer
                </p>
              </div>
            </div>
            <button
              type="button"
              onClick={() => {
                const toggled = { ...aqiDraft, isEnabled: !aqiDraft.isEnabled };
                setAqiDraft(toggled);
                onUpdateAqiConfig(toggled);
              }}
            >
              <StatusPill
                label={aqiDraft.isEnabled ? 'Banner Tampil' : 'Disembunyikan'}
                tone={aqiDraft.isEnabled ? 'emerald' : 'neutral'}
              />
            </button>
          </div>

          <div className="p-4 space-y-3 text-xs">
            <div className="grid grid-cols-3 gap-2.5">
              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">Label zona</label>
                <input
                  type="text"
                  value={aqiDraft.zoneLabel}
                  onChange={(e) => setAqiDraft({ ...aqiDraft, zoneLabel: e.target.value })}
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 font-mono text-xs"
                />
              </div>
              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">Skor AQI</label>
                <input
                  type="number"
                  value={aqiDraft.aqiScore}
                  onChange={(e) =>
                    setAqiDraft({ ...aqiDraft, aqiScore: Number(e.target.value) })
                  }
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 font-mono text-xs"
                />
              </div>
              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">Kelembaban (%)</label>
                <input
                  type="number"
                  value={aqiDraft.humidityPct}
                  onChange={(e) =>
                    setAqiDraft({ ...aqiDraft, humidityPct: Number(e.target.value) })
                  }
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 font-mono text-xs"
                />
              </div>
            </div>

            <div>
              <label className="block font-medium text-[#0F1D1B] mb-1">
                Layanan yang didorong
              </label>
              <input
                type="text"
                value={aqiDraft.recommendedService}
                onChange={(e) =>
                  setAqiDraft({ ...aqiDraft, recommendedService: e.target.value })
                }
                className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 text-xs"
              />
            </div>

            <div>
              <label className="block font-medium text-[#0F1D1B] mb-1">Pesan banner</label>
              <textarea
                rows={2}
                value={aqiDraft.headline}
                onChange={(e) => setAqiDraft({ ...aqiDraft, headline: e.target.value })}
                className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 text-xs"
              />
            </div>

            <div className="flex justify-end">
              <button
                type="button"
                onClick={() => onUpdateAqiConfig(aqiDraft)}
                className="rounded bg-[#0F766E] hover:bg-[#115E59] px-3.5 py-1.5 text-xs font-semibold text-white"
              >
                Simpan pengaturan banner
              </button>
            </div>
          </div>
        </div>
      </div>

      {/* Create Voucher Modal */}
      {showVoucherModal && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-[#0F1D1B]/40 p-4"
          onClick={() => setShowVoucherModal(false)}
        >
          <div
            className="w-full max-w-md rounded-md border border-[#DCE3E0] bg-white p-5 shadow-xl space-y-4"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between border-b border-[#DCE3E0] pb-3">
              <h3 className="text-sm font-bold text-[#0F1D1B]">Terbitkan kode promo baru</h3>
              <button
                type="button"
                onClick={() => setShowVoucherModal(false)}
                className="text-xs text-[#526360]"
              >
                Tutup
              </button>
            </div>

            <form onSubmit={handleVoucherSubmit} className="space-y-3 text-xs">
              <div className="grid grid-cols-2 gap-2.5">
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Kode kupon</label>
                  <input
                    type="text"
                    required
                    value={vCode}
                    onChange={(e) => setVCode(e.target.value.toUpperCase())}
                    placeholder="SAINSDATA25"
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 font-mono font-bold uppercase focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Segmen target</label>
                  <input
                    type="text"
                    value={vSegment}
                    onChange={(e) => setVSegment(e.target.value)}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
              </div>

              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">Nama kampanye</label>
                <input
                  type="text"
                  required
                  value={vTitle}
                  onChange={(e) => setVTitle(e.target.value)}
                  placeholder="Diskon Mahasiswa Baru Pogung"
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>

              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">
                  Email customer khusus (opsional)
                </label>
                <input
                  type="email"
                  value={vTargetEmail}
                  onChange={(e) => setVTargetEmail(e.target.value)}
                  placeholder="Kosongkan untuk promo umum"
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>

              <div className="grid grid-cols-3 gap-2.5">
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Tipe</label>
                  <select
                    value={vType}
                    onChange={(e) => setVType(e.target.value as 'percentage' | 'fixed')}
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
                    value={vVal}
                    onChange={(e) => setVVal(Number(e.target.value))}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 font-mono"
                  />
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Min. order</label>
                  <input
                    type="number"
                    min={0}
                    step={5000}
                    value={vMinOrder}
                    onChange={(e) => setVMinOrder(Number(e.target.value))}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 font-mono"
                  />
                </div>
              </div>

              <div className="grid grid-cols-2 gap-2.5">
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Batas kuota</label>
                  <input
                    type="number"
                    min={1}
                    value={vLimit}
                    onChange={(e) => setVLimit(Number(e.target.value))}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 font-mono"
                  />
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Kedaluwarsa</label>
                  <input
                    type="date"
                    value={vExpires}
                    onChange={(e) => setVExpires(e.target.value)}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 font-mono"
                  />
                </div>
              </div>

              <div className="flex justify-end gap-2 pt-3 border-t border-[#DCE3E0]">
                <button
                  type="button"
                  onClick={() => setShowVoucherModal(false)}
                  className="rounded border border-[#DCE3E0] px-3 py-1.5 text-[#526360]"
                >
                  Batal
                </button>
                <button
                  type="submit"
                  className="rounded bg-[#0F766E] hover:bg-[#115E59] px-4 py-1.5 font-semibold text-white"
                >
                  Aktifkan kupon
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Create Service Modal */}
      {showServiceModal && onCreateService && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-[#0F1D1B]/40 p-4"
          onClick={() => setShowServiceModal(false)}
        >
          <div
            className="w-full max-w-md rounded-md border border-[#DCE3E0] bg-white p-5 shadow-xl space-y-4"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between border-b border-[#DCE3E0] pb-3">
              <h3 className="text-sm font-bold text-[#0F1D1B]">Tambah layanan baru</h3>
              <button
                type="button"
                onClick={() => setShowServiceModal(false)}
                className="text-xs text-[#526360]"
              >
                Tutup
              </button>
            </div>

            <form
              onSubmit={(e) => {
                e.preventDefault();
                if (!sTitle.trim() || sPrice < 1000) return;
                onCreateService({
                  title: sTitle.trim(),
                  category: sCategory.trim() || 'Harian / Rutin',
                  basePrice: Number(sPrice) || 50000,
                  priceUnit: sUnit.trim() || 'per paket',
                  estimatedHours: Number(sHours) || 2,
                });
                setShowServiceModal(false);
                setSTitle('');
              }}
              className="space-y-3 text-xs"
            >
              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">Nama layanan</label>
                <input
                  type="text"
                  required
                  value={sTitle}
                  onChange={(e) => setSTitle(e.target.value)}
                  placeholder="Contoh: Pembersihan Kamar Kos"
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>

              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">Kategori</label>
                <input
                  type="text"
                  value={sCategory}
                  onChange={(e) => setSCategory(e.target.value)}
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>

              <div className="grid grid-cols-3 gap-2">
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Harga (Rp)</label>
                  <input
                    type="number"
                    min={1000}
                    step={5000}
                    value={sPrice}
                    onChange={(e) => setSPrice(Number(e.target.value))}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 font-mono"
                  />
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Estimasi (jam)</label>
                  <input
                    type="number"
                    min={0.5}
                    step={0.5}
                    value={sHours}
                    onChange={(e) => setSHours(Number(e.target.value))}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 font-mono"
                  />
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Satuan</label>
                  <input
                    type="text"
                    value={sUnit}
                    onChange={(e) => setSUnit(e.target.value)}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5"
                  />
                </div>
              </div>

              <div className="flex justify-end gap-2 pt-3 border-t border-[#DCE3E0]">
                <button
                  type="button"
                  onClick={() => setShowServiceModal(false)}
                  className="rounded border border-[#DCE3E0] px-3 py-1.5 text-[#526360]"
                >
                  Batal
                </button>
                <button
                  type="submit"
                  className="rounded bg-[#0F766E] hover:bg-[#115E59] px-4 py-1.5 font-semibold text-white"
                >
                  Simpan layanan
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};

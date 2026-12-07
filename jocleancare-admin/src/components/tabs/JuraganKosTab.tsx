import React, { useMemo, useState } from 'react';
import { Building2, ExternalLink, Plus, Wrench } from 'lucide-react';
import {
  DiyZone,
  KosBulkBooking,
  KosIncidentReport,
} from '../../types/admin';
import {
  DIY_ZONES,
  formatCompactRupiah,
  formatRupiah,
  sanitizeWhatsappNumber,
} from '../../lib/format';
import { StatusPill } from '../common/StatusPill';
import { TelemetryStrip } from '../common/TelemetryStrip';

interface JuraganKosTabProps {
  bulkOrders: KosBulkBooking[];
  incidents: KosIncidentReport[];
  searchQuery: string;
  onUpdateBulkStatus: (id: string, status: KosBulkBooking['status'], assignedCleaners?: number) => void;
  onCreateBulkOrder: (order: KosBulkBooking) => void;
  onUpdateIncident: (
    id: string,
    status: KosIncidentReport['status'],
    technician?: string
  ) => void;
}

const BULK_STATUS_META: Record<
  KosBulkBooking['status'],
  { label: string; tone: 'amber' | 'sky' | 'pine' | 'emerald' }
> = {
  pending: { label: 'Menunggu Alokasi', tone: 'amber' },
  scheduled: { label: 'Terjadwal', tone: 'sky' },
  inProgress: { label: 'Pengerjaan Massal', tone: 'pine' },
  completed: { label: 'Selesai', tone: 'emerald' },
};

const INCIDENT_STATUS_TONE: Record<
  KosIncidentReport['status'],
  'amber' | 'sky' | 'emerald'
> = {
  'Menunggu Teknisi': 'amber',
  'Dalam Perbaikan': 'sky',
  'Selesai Diganti': 'emerald',
};

export const JuraganKosTab: React.FC<JuraganKosTabProps> = ({
  bulkOrders,
  incidents,
  searchQuery,
  onUpdateBulkStatus,
  onCreateBulkOrder,
  onUpdateIncident,
}) => {
  const [subTab, setSubTab] = useState<'bulk' | 'incidents'>('bulk');
  const [showAddBulk, setShowAddBulk] = useState(false);

  const [propertyName, setPropertyName] = useState('');
  const [ownerName, setOwnerName] = useState('');
  const [ownerPhone, setOwnerPhone] = useState('');
  const [zone, setZone] = useState<DiyZone>('Sleman');
  const [roomCount, setRoomCount] = useState(10);
  const [turnoverDate, setTurnoverDate] = useState('2026-12-08');

  const filteredBulk = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    if (!q) return bulkOrders;
    return bulkOrders.filter(
      (b) =>
        b.id.toLowerCase().includes(q) ||
        b.propertyName.toLowerCase().includes(q) ||
        b.ownerName.toLowerCase().includes(q)
    );
  }, [bulkOrders, searchQuery]);

  const filteredIncidents = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    if (!q) return incidents;
    return incidents.filter(
      (inc) =>
        inc.id.toLowerCase().includes(q) ||
        inc.propertyName.toLowerCase().includes(q) ||
        inc.room.toLowerCase().includes(q) ||
        inc.issue.toLowerCase().includes(q)
    );
  }, [incidents, searchQuery]);

  const metrics = useMemo(() => {
    const totalRooms = bulkOrders
      .filter((b) => b.status !== 'completed')
      .reduce((acc, b) => acc + b.roomCount, 0);
    const totalB2bValue = bulkOrders.reduce((acc, b) => acc + b.netTotal, 0);
    const openInc = incidents.filter((i) => i.status !== 'Selesai Diganti').length;

    return [
      {
        label: 'Order massal kos aktif',
        value: String(bulkOrders.filter((b) => b.status !== 'completed').length),
        detail: `${totalRooms} kamar kos dalam antrean bersih serentak`,
        tone: 'pine' as const,
      },
      {
        label: 'Total kontrak B2B',
        value: formatCompactRupiah(totalB2bValue),
        detail: 'Skema diskon bertingkat 20% (5-9 kmr) & 25% (>=10 kmr)',
      },
      {
        label: 'Tiket kerusakan terbuka',
        value: String(openInc),
        detail:
          openInc > 0
            ? 'Laporan kerusakan dari mitra cleaner di lapangan'
            : 'Seluruh kerusakan kamar sudah tertangani',
        tone: openInc > 0 ? ('rose' as const) : ('default' as const),
      },
      {
        label: 'Rata-rata skala kontrak',
        value: `${Math.round(
          bulkOrders.reduce((acc, b) => acc + b.roomCount, 0) /
            Math.max(bulkOrders.length, 1)
        )} kamar`,
        detail: 'Fokus area Pogung, Samirono & Seturan',
      },
    ];
  }, [bulkOrders, incidents]);

  const previewDiscountPct = roomCount >= 10 ? 25 : roomCount >= 5 ? 20 : 0;
  const previewNetTotal = Math.round(roomCount * 45000 * (1 - previewDiscountPct / 100));

  const handleBulkSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!propertyName.trim() || !ownerName.trim()) return;

    const newBulk: KosBulkBooking = {
      id: `KOS-B2B-${Math.floor(110 + Math.random() * 880)}`,
      propertyName: propertyName.trim(),
      ownerName: ownerName.trim(),
      ownerPhone: ownerPhone.trim() || '+62 812-0000-0000',
      zone,
      roomCount: Number(roomCount) || 5,
      turnoverDate,
      discountPct: previewDiscountPct,
      netTotal: previewNetTotal,
      assignedCleaners: Math.max(1, Math.ceil(roomCount / 4)),
      status: 'scheduled',
    };

    onCreateBulkOrder(newBulk);
    setShowAddBulk(false);
    setPropertyName('');
    setOwnerName('');
    setOwnerPhone('');
  };

  return (
    <div className="space-y-4">
      <TelemetryStrip items={metrics} />

      {/* Sub-navigation */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 border border-[#DCE3E0] bg-white rounded-md px-3.5 py-2.5">
        <div className="flex items-center gap-1.5">
          <button
            type="button"
            onClick={() => setSubTab('bulk')}
            className={`inline-flex items-center gap-1.5 rounded border px-3 py-1.5 text-xs font-medium transition-colors ${
              subTab === 'bulk'
                ? 'border-[#0F766E] bg-[#E6F3F1] text-[#0F766E]'
                : 'border-transparent bg-[#F6F8F7] text-[#526360] hover:text-[#0F1D1B]'
            }`}
          >
            <Building2 className="h-3.5 w-3.5" />
            <span>Booking massal kos ({filteredBulk.length})</span>
          </button>
          <button
            type="button"
            onClick={() => setSubTab('incidents')}
            className={`inline-flex items-center gap-1.5 rounded border px-3 py-1.5 text-xs font-medium transition-colors ${
              subTab === 'incidents'
                ? 'border-[#0F766E] bg-[#E6F3F1] text-[#0F766E]'
                : 'border-transparent bg-[#F6F8F7] text-[#526360] hover:text-[#0F1D1B]'
            }`}
          >
            <Wrench className="h-3.5 w-3.5" />
            <span>Laporan kerusakan ({filteredIncidents.length})</span>
          </button>
        </div>

        {subTab === 'bulk' && (
          <button
            type="button"
            onClick={() => setShowAddBulk(true)}
            className="inline-flex items-center gap-1.5 rounded bg-[#0F766E] hover:bg-[#115E59] px-3 py-1.5 text-xs font-semibold text-white"
          >
            <Plus className="h-3.5 w-3.5" />
            <span>Catat kontrak massal</span>
          </button>
        )}
      </div>

      {subTab === 'bulk' ? (
        <div className="border border-[#DCE3E0] bg-white rounded-md overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full border-collapse text-left text-xs">
              <thead>
                <tr className="border-b border-[#DCE3E0] bg-[#F6F8F7] text-[11px] font-semibold text-[#526360]">
                  <th className="py-2.5 px-3.5">ID kontrak</th>
                  <th className="py-2.5 px-3.5">Properti & pemilik kos</th>
                  <th className="py-2.5 px-3.5">Tanggal serentak</th>
                  <th className="py-2.5 px-3.5 text-right">Volume & diskon</th>
                  <th className="py-2.5 px-3.5 text-right">Total tagihan</th>
                  <th className="py-2.5 px-3.5">Status</th>
                  <th className="py-2.5 px-3.5 text-right">Kelola</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#E7ECEA]">
                {filteredBulk.map((b) => {
                  const meta = BULK_STATUS_META[b.status];
                  return (
                    <tr key={b.id} className="hover:bg-[#F6F8F7]/80">
                      <td className="py-3 px-3.5 font-mono font-semibold text-[#0F766E]">
                        {b.id}
                      </td>
                      <td className="py-3 px-3.5">
                        <div className="font-semibold text-[#0F1D1B]">{b.propertyName}</div>
                        <div className="text-[11px] text-[#526360] flex items-center gap-2 mt-0.5">
                          <span>{b.ownerName}</span>
                          <a
                            href={`https://wa.me/${sanitizeWhatsappNumber(b.ownerPhone)}`}
                            target="_blank"
                            rel="noreferrer"
                            className="inline-flex items-center gap-0.5 text-[#0F766E] hover:underline font-mono"
                          >
                            WA <ExternalLink className="h-2.5 w-2.5" />
                          </a>
                        </div>
                      </td>
                      <td className="py-3 px-3.5 whitespace-nowrap">
                        <div className="font-mono text-[#0F1D1B]">{b.turnoverDate}</div>
                        <div className="text-[11px] text-[#526360]">{b.zone}</div>
                      </td>
                      <td className="py-3 px-3.5 text-right whitespace-nowrap">
                        <div className="font-mono font-semibold text-[#0F1D1B]">
                          {b.roomCount} kamar
                        </div>
                        <div className="text-[11px] text-[#0F766E]">
                          Diskon B2B {b.discountPct}% • {b.assignedCleaners} mitra
                        </div>
                      </td>
                      <td className="py-3 px-3.5 text-right font-mono font-bold text-[#0F1D1B] whitespace-nowrap">
                        {formatRupiah(b.netTotal)}
                      </td>
                      <td className="py-3 px-3.5 whitespace-nowrap">
                        <StatusPill label={meta.label} tone={meta.tone} />
                      </td>
                      <td className="py-3 px-3.5 text-right whitespace-nowrap">
                        <select
                          value={b.status}
                          aria-label={`Ubah status kontrak ${b.id}`}
                          onChange={(e) => {
                            const next = e.target.value as KosBulkBooking['status'];
                            const suggestedCleaners =
                              b.assignedCleaners > 0
                                ? b.assignedCleaners
                                : Math.max(1, Math.ceil(b.roomCount / 4));
                            onUpdateBulkStatus(b.id, next, suggestedCleaners);
                          }}
                          className="rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2 py-1 text-[11px] text-[#0F1D1B] focus:border-[#0F766E] focus:outline-none"
                        >
                          <option value="pending">Menunggu Alokasi</option>
                          <option value="scheduled">Jadwalkan Armada</option>
                          <option value="inProgress">Mulai Pengerjaan</option>
                          <option value="completed">Selesai</option>
                        </select>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        </div>
      ) : (
        <div className="border border-[#DCE3E0] bg-white rounded-md overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full border-collapse text-left text-xs">
              <thead>
                <tr className="border-b border-[#DCE3E0] bg-[#F6F8F7] text-[11px] font-semibold text-[#526360]">
                  <th className="py-2.5 px-3.5">Kode tiket</th>
                  <th className="py-2.5 px-3.5">Properti & kamar</th>
                  <th className="py-2.5 px-3.5">Temuan kerusakan</th>
                  <th className="py-2.5 px-3.5">Pelapor (mitra)</th>
                  <th className="py-2.5 px-3.5">Prioritas</th>
                  <th className="py-2.5 px-3.5">Status penanganan</th>
                  <th className="py-2.5 px-3.5 text-right">Perbarui</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#E7ECEA]">
                {filteredIncidents.map((inc) => (
                  <tr key={inc.id} className="hover:bg-[#F6F8F7]/80">
                    <td className="py-3 px-3.5 font-mono font-semibold text-[#0F766E]">
                      {inc.id}
                    </td>
                    <td className="py-3 px-3.5">
                      <div className="font-semibold text-[#0F1D1B]">{inc.propertyName}</div>
                      <div className="text-[11px] text-[#526360]">{inc.room}</div>
                    </td>
                    <td className="py-3 px-3.5 max-w-[260px]">
                      <div className="text-[#0F1D1B] leading-snug">{inc.issue}</div>
                      {inc.assignedTechnician && (
                        <div className="text-[11px] text-[#0F766E] mt-0.5">
                          Teknisi: {inc.assignedTechnician}
                        </div>
                      )}
                    </td>
                    <td className="py-3 px-3.5 whitespace-nowrap">
                      <div className="font-medium text-[#0F1D1B]">{inc.reportedBy}</div>
                      <div className="text-[11px] text-[#526360]">{inc.reportedAt}</div>
                    </td>
                    <td className="py-3 px-3.5 whitespace-nowrap">
                      <StatusPill
                        label={inc.priority}
                        tone={
                          inc.priority === 'Tinggi'
                            ? 'rose'
                            : inc.priority === 'Sedang'
                            ? 'amber'
                            : 'neutral'
                        }
                      />
                    </td>
                    <td className="py-3 px-3.5 whitespace-nowrap">
                      <StatusPill
                        label={inc.status}
                        tone={INCIDENT_STATUS_TONE[inc.status]}
                      />
                    </td>
                    <td className="py-3 px-3.5 text-right whitespace-nowrap">
                      <select
                        value={inc.status}
                        aria-label={`Ubah status tiket ${inc.id}`}
                        onChange={(e) => {
                          const next = e.target.value as KosIncidentReport['status'];
                          onUpdateIncident(
                            inc.id,
                            next,
                            inc.assignedTechnician || 'Tim Teknisi Mitra JoClean'
                          );
                        }}
                        className="rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2 py-1 text-[11px] text-[#0F1D1B] focus:border-[#0F766E] focus:outline-none"
                      >
                        <option value="Menunggu Teknisi">Menunggu Teknisi</option>
                        <option value="Dalam Perbaikan">Dalam Perbaikan</option>
                        <option value="Selesai Diganti">Selesai Diganti</option>
                      </select>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Add Bulk Contract Modal */}
      {showAddBulk && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-[#0F1D1B]/40 p-4"
          onClick={() => setShowAddBulk(false)}
        >
          <div
            className="w-full max-w-md rounded-md border border-[#DCE3E0] bg-white p-5 shadow-xl space-y-4"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between border-b border-[#DCE3E0] pb-3">
              <h3 className="text-sm font-bold text-[#0F1D1B]">
                Catat booking massal Juragan Kos
              </h3>
              <button
                type="button"
                onClick={() => setShowAddBulk(false)}
                className="text-xs text-[#526360]"
              >
                Tutup
              </button>
            </div>

            <form onSubmit={handleBulkSubmit} className="space-y-3 text-xs">
              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">Nama properti kos</label>
                <input
                  type="text"
                  required
                  value={propertyName}
                  onChange={(e) => setPropertyName(e.target.value)}
                  placeholder="Contoh: Kos Putri Sekip Indah (20 Kamar)"
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>

              <div className="grid grid-cols-2 gap-2.5">
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Pemilik / pengelola</label>
                  <input
                    type="text"
                    required
                    value={ownerName}
                    onChange={(e) => setOwnerName(e.target.value)}
                    placeholder="Bapak / Ibu..."
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">No. WhatsApp</label>
                  <input
                    type="text"
                    value={ownerPhone}
                    onChange={(e) => setOwnerPhone(e.target.value)}
                    placeholder="+62 811-xxxx-xxx"
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 font-mono focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
              </div>

              <div className="grid grid-cols-3 gap-2.5">
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Wilayah</label>
                  <select
                    value={zone}
                    onChange={(e) => setZone(e.target.value as DiyZone)}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2 py-1.5 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  >
                    {DIY_ZONES.map((z) => (
                      <option key={z} value={z}>
                        {z}
                      </option>
                    ))}
                  </select>
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Jumlah kamar</label>
                  <input
                    type="number"
                    min={1}
                    max={80}
                    value={roomCount}
                    onChange={(e) => setRoomCount(Number(e.target.value))}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 font-mono focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Tanggal</label>
                  <input
                    type="date"
                    value={turnoverDate}
                    onChange={(e) => setTurnoverDate(e.target.value)}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2 py-1.5 font-mono focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
              </div>

              <div className="rounded border border-[#BEE3DD] bg-[#E6F3F1] px-3 py-2 flex items-center justify-between">
                <span className="text-[#0F766E] font-medium">
                  Estimasi (Diskon B2B {previewDiscountPct}%)
                </span>
                <span className="font-mono font-bold text-[#0F1D1B]">
                  {formatRupiah(previewNetTotal)}
                </span>
              </div>

              <div className="flex justify-end gap-2 pt-2 border-t border-[#DCE3E0]">
                <button
                  type="button"
                  onClick={() => setShowAddBulk(false)}
                  className="rounded border border-[#DCE3E0] px-3 py-1.5 text-[#526360]"
                >
                  Batal
                </button>
                <button
                  type="submit"
                  className="rounded bg-[#0F766E] hover:bg-[#115E59] px-4 py-1.5 font-semibold text-white"
                >
                  Simpan & jadwalkan
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};

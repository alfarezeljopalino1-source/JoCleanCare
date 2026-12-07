import React, { useMemo, useState } from 'react';
import { BellRing, Send } from 'lucide-react';
import { AuditLog } from '../../types/admin';
import { StatusPill } from '../common/StatusPill';

interface AuditTabProps {
  logs: AuditLog[];
  searchQuery: string;
  onSendBroadcast: (segment: string, title: string, body: string) => void;
}

const LEVEL_TONE: Record<AuditLog['level'], 'pine' | 'amber' | 'rose'> = {
  info: 'pine',
  warning: 'amber',
  security: 'rose',
};

export const AuditTab: React.FC<AuditTabProps> = ({
  logs,
  searchQuery,
  onSendBroadcast,
}) => {
  const [levelFilter, setLevelFilter] = useState<'all' | AuditLog['level']>('all');
  const [segment, setSegment] = useState('Mahasiswa Kos Sleman (UGM/UNY)');
  const [title, setTitle] = useState('');
  const [body, setBody] = useState('');

  const filteredLogs = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    return logs.filter((l) => {
      if (levelFilter !== 'all' && l.level !== levelFilter) return false;
      if (!q) return true;
      return (
        l.action.toLowerCase().includes(q) ||
        l.targetId.toLowerCase().includes(q) ||
        l.details.toLowerCase().includes(q) ||
        l.adminName.toLowerCase().includes(q)
      );
    });
  }, [logs, levelFilter, searchQuery]);

  const handleBroadcast = (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim() || !body.trim()) return;
    onSendBroadcast(segment, title.trim(), body.trim());
    setTitle('');
    setBody('');
  };

  return (
    <div className="space-y-4">
      {/* Push Notification Broadcaster */}
      <div className="border border-[#DCE3E0] bg-white rounded-md p-4 space-y-3">
        <div className="flex items-center gap-2 border-b border-[#E7ECEA] pb-3">
          <BellRing className="h-4 w-4 text-[#0F766E]" />
          <div>
            <h2 className="text-xs font-bold text-[#0F1D1B]">
              Kirim broadcast push notification (FCM)
            </h2>
            <p className="text-[11px] text-[#526360]">
              Setiap pengiriman tercatat otomatis di log audit untuk mencegah spam promo
            </p>
          </div>
        </div>

        <form onSubmit={handleBroadcast} className="grid grid-cols-1 md:grid-cols-12 gap-3 text-xs">
          <div className="md:col-span-3">
            <label className="block font-medium text-[#0F1D1B] mb-1">Target segmen</label>
            <select
              value={segment}
              onChange={(e) => setSegment(e.target.value)}
              className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 text-xs"
            >
              <option value="Mahasiswa Kos Sleman (UGM/UNY)">Mahasiswa Kos Sleman</option>
              <option value="Pelanggan Rumah Tangga DIY">Rumah Tangga DIY</option>
              <option value="Juragan Kos B2B">Juragan Kos B2B</option>
              <option value="Seluruh Mitra Cleaner Siaga">Mitra Cleaner Siaga</option>
            </select>
          </div>

          <div className="md:col-span-3">
            <label className="block font-medium text-[#0F1D1B] mb-1">Judul notifikasi</label>
            <input
              type="text"
              required
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="Contoh: Kelembaban Jogja Tinggi!"
              className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 text-xs focus:border-[#0F766E] focus:bg-white focus:outline-none"
            />
          </div>

          <div className="md:col-span-4">
            <label className="block font-medium text-[#0F1D1B] mb-1">Isi pesan singkat</label>
            <input
              type="text"
              required
              value={body}
              onChange={(e) => setBody(e.target.value)}
              placeholder="Pakai kode JOCLEANKOS hemat 35% hari ini."
              className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 text-xs focus:border-[#0F766E] focus:bg-white focus:outline-none"
            />
          </div>

          <div className="md:col-span-2 flex items-end">
            <button
              type="submit"
              className="w-full inline-flex items-center justify-center gap-1.5 rounded bg-[#0F766E] hover:bg-[#115E59] px-3 py-1.5 text-xs font-semibold text-white"
            >
              <Send className="h-3.5 w-3.5" />
              Kirim notif
            </button>
          </div>
        </form>
      </div>

      {/* Audit Log Ledger */}
      <div className="border border-[#DCE3E0] bg-white rounded-md overflow-hidden">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 border-b border-[#DCE3E0] px-4 py-3">
          <div>
            <h2 className="text-xs font-bold text-[#0F1D1B]">
              Catatan audit intervensi sistem ({filteredLogs.length})
            </h2>
            <p className="text-[11px] text-[#526360]">
              Urutan kronologis terbaru setiap mutasi status, tarif, KYC, dan pencairan dana
            </p>
          </div>
          <div className="flex items-center gap-1.5">
            {(
              [
                { id: 'all', label: 'Semua' },
                { id: 'info', label: 'Operasional' },
                { id: 'warning', label: 'Peringatan' },
                { id: 'security', label: 'Keamanan & Dana' },
              ] as const
            ).map((f) => (
              <button
                key={f.id}
                type="button"
                onClick={() => setLevelFilter(f.id)}
                className={`rounded border px-2.5 py-1 text-[11px] font-medium ${
                  levelFilter === f.id
                    ? 'border-[#0F766E] bg-[#E6F3F1] text-[#0F766E]'
                    : 'border-transparent bg-[#F6F8F7] text-[#526360] hover:text-[#0F1D1B]'
                }`}
              >
                {f.label}
              </button>
            ))}
          </div>
        </div>

        <div className="divide-y divide-[#E7ECEA]">
          {filteredLogs.length === 0 ? (
            <div className="py-10 text-center text-xs text-[#526360]">
              Tidak ada log audit yang sesuai filter.
            </div>
          ) : (
            filteredLogs.map((log) => (
              <div
                key={log.id}
                className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 px-4 py-3 text-xs hover:bg-[#F6F8F7]/80"
              >
                <div className="space-y-1 min-w-0">
                  <div className="flex items-center gap-2 flex-wrap">
                    <StatusPill label={log.action} tone={LEVEL_TONE[log.level]} />
                    <span className="font-mono text-[11px] font-semibold text-[#0F1D1B]">
                      {log.targetId}
                    </span>
                    <span className="text-[11px] text-[#526360]">oleh {log.adminName}</span>
                  </div>
                  <p className="text-[#0F1D1B] leading-snug">{log.details}</p>
                </div>
                <span className="font-mono text-[11px] text-[#647571] shrink-0">
                  {log.timestamp}
                </span>
              </div>
            ))
          )}
        </div>
      </div>
    </div>
  );
};

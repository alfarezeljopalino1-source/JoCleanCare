import React, { useMemo, useState } from 'react';
import {
  CheckCircle2,
  ExternalLink,
  Plus,
  ShieldCheck,
  UserCheck,
  UserX,
} from 'lucide-react';
import {
  CleanerProfile,
  DiyZone,
  VerificationStatus,
} from '../../types/admin';
import {
  DIY_ZONES,
  formatCompactRupiah,
  formatRupiah,
  sanitizeWhatsappNumber,
} from '../../lib/format';
import { StatusPill } from '../common/StatusPill';
import { TelemetryStrip } from '../common/TelemetryStrip';
import { SlideDrawer } from '../common/SlideDrawer';

interface FleetTabProps {
  cleaners: CleanerProfile[];
  searchQuery: string;
  onToggleDuty: (cleanerId: string) => void;
  onUpdateVerification: (
    cleanerId: string,
    status: VerificationStatus,
    flags?: { skck?: boolean; health?: boolean }
  ) => void;
  onRegisterCleaner: (cleaner: CleanerProfile) => void;
}

const VERIFICATION_META: Record<
  VerificationStatus,
  { label: string; tone: 'emerald' | 'amber' | 'rose' }
> = {
  verified: { label: 'Terverifikasi', tone: 'emerald' },
  pending: { label: 'Perlu Review KYC', tone: 'amber' },
  suspended: { label: 'Ditangguhkan', tone: 'rose' },
};

export const FleetTab: React.FC<FleetTabProps> = ({
  cleaners,
  searchQuery,
  onToggleDuty,
  onUpdateVerification,
  onRegisterCleaner,
}) => {
  const [statusFilter, setStatusFilter] = useState<'all' | VerificationStatus>('all');
  const [zoneFilter, setZoneFilter] = useState<string>('all');
  const [selectedCleanerId, setSelectedCleanerId] = useState<string | null>(null);
  const [showRegisterModal, setShowRegisterModal] = useState(false);

  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [role, setRole] = useState('Spesialis Deep Cleaning Rumah');
  const [phone, setPhone] = useState('');
  const [subCluster, setSubCluster] = useState<DiyZone>('Sleman');
  const [zoneDetail, setZoneDetail] = useState('Sleman (Pogung / Jakal)');
  const [bankAccount, setBankAccount] = useState('');
  const [expYears, setExpYears] = useState(2);
  const [hasSkck, setHasSkck] = useState(true);
  const [hasHealth, setHasHealth] = useState(true);

  const selectedCleaner = useMemo(
    () => cleaners.find((c) => c.id === selectedCleanerId) || null,
    [cleaners, selectedCleanerId]
  );

  const filteredCleaners = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    return cleaners.filter((c) => {
      if (statusFilter !== 'all' && c.verificationStatus !== statusFilter) return false;
      if (zoneFilter !== 'all' && c.subCluster !== zoneFilter) return false;
      if (!q) return true;
      return (
        c.name.toLowerCase().includes(q) ||
        c.role.toLowerCase().includes(q) ||
        c.zone.toLowerCase().includes(q) ||
        c.phoneNumber.toLowerCase().includes(q)
      );
    });
  }, [cleaners, statusFilter, zoneFilter, searchQuery]);

  const metrics = useMemo(() => {
    const verified = cleaners.filter((c) => c.verificationStatus === 'verified');
    const onDuty = verified.filter((c) => c.isOnDuty).length;
    const pending = cleaners.filter((c) => c.verificationStatus === 'pending').length;
    const totalWallet = cleaners.reduce((acc, c) => acc + c.walletBalance, 0);

    return [
      {
        label: 'Mitra terverifikasi',
        value: `${verified.length} / ${cleaners.length}`,
        detail: `${onDuty} mitra sedang siaga menerima order`,
        tone: 'pine' as const,
      },
      {
        label: 'Antrean review KYC',
        value: String(pending),
        detail: pending > 0 ? 'Menunggu pengesahan SKCK / lab sehat' : 'Semua berkas mitra bersih',
        tone: pending > 0 ? ('amber' as const) : ('default' as const),
      },
      {
        label: 'Rata-rata rating armada',
        value: `${(
          cleaners.reduce((sum, c) => sum + c.rating, 0) / Math.max(cleaners.length, 1)
        ).toFixed(2)} ★`,
        detail: 'Standar minimum kelayakan 4.60 ★',
      },
      {
        label: 'Total saldo dompet mitra',
        value: formatCompactRupiah(totalWallet),
        detail: 'Hak mitra yang belum dicairkan',
      },
    ];
  }, [cleaners]);

  const handleRegisterSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim() || !phone.trim()) return;

    const initials = name
      .trim()
      .split(/\s+/)
      .map((w) => w[0])
      .join('')
      .slice(0, 2)
      .toUpperCase();

    const created: CleanerProfile = {
      id: `cleaner-${Date.now().toString().slice(-4)}`,
      name: name.trim(),
      email: email.trim().toLowerCase() || undefined,
      role: role.trim(),
      rating: 0.0,
      totalJobs: 0,
      experienceYears: Number(expYears) || 1,
      completionRate: 100,
      isVerifiedPoliceRecord: hasSkck,
      isHealthCheckPassed: hasHealth,
      avatarInitials: initials || 'MK',
      phoneNumber: phone.trim(),
      zone: zoneDetail.trim(),
      subCluster,
      isOnDuty: hasSkck && hasHealth,
      verificationStatus: hasSkck && hasHealth ? 'verified' : 'pending',
      walletBalance: 0,
      bankAccount: bankAccount.trim() || 'BCA (Belum diisi)',
    };

    onRegisterCleaner(created);
    setShowRegisterModal(false);
    setName('');
    setEmail('');
    setPhone('');
    setBankAccount('');
  };

  return (
    <div className="space-y-4">
      <TelemetryStrip items={metrics} />

      {/* Toolbar */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 border border-[#DCE3E0] bg-white rounded-md px-3.5 py-2.5">
        <div className="flex items-center gap-1.5 flex-wrap">
          {(
            [
              { id: 'all', label: `Semua (${cleaners.length})` },
              {
                id: 'pending',
                label: `Perlu Review (${
                  cleaners.filter((c) => c.verificationStatus === 'pending').length
                })`,
              },
              { id: 'verified', label: 'Terverifikasi' },
              { id: 'suspended', label: 'Ditangguhkan' },
            ] as const
          ).map((item) => (
            <button
              key={item.id}
              type="button"
              onClick={() => setStatusFilter(item.id)}
              className={`rounded px-2.5 py-1 text-xs font-medium border transition-colors ${
                statusFilter === item.id
                  ? 'border-[#0F766E] bg-[#E6F3F1] text-[#0F766E]'
                  : 'border-transparent bg-[#F6F8F7] text-[#526360] hover:text-[#0F1D1B]'
              }`}
            >
              {item.label}
            </button>
          ))}
        </div>

        <div className="flex items-center gap-2">
          <select
            value={zoneFilter}
            onChange={(e) => setZoneFilter(e.target.value)}
            aria-label="Filter klaster mitra"
            className="rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 text-xs text-[#0F1D1B] focus:border-[#0F766E] focus:bg-white focus:outline-none"
          >
            <option value="all">Semua klaster</option>
            {DIY_ZONES.map((z) => (
              <option key={z} value={z}>
                {z}
              </option>
            ))}
          </select>

          <button
            type="button"
            onClick={() => setShowRegisterModal(true)}
            className="inline-flex items-center gap-1.5 rounded bg-[#0F766E] hover:bg-[#115E59] px-3 py-1.5 text-xs font-semibold text-white"
          >
            <Plus className="h-3.5 w-3.5" />
            <span>Daftarkan mitra baru</span>
          </button>
        </div>
      </div>

      {/* Cleaner Ledger Table */}
      <div className="border border-[#DCE3E0] bg-white rounded-md overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full border-collapse text-left text-xs">
            <thead>
              <tr className="border-b border-[#DCE3E0] bg-[#F6F8F7] text-[11px] font-semibold text-[#526360]">
                <th className="py-2.5 px-3.5">Mitra & keahlian</th>
                <th className="py-2.5 px-3.5">Zona operasi</th>
                <th className="py-2.5 px-3.5">Berkas SKCK & sehat</th>
                <th className="py-2.5 px-3.5 text-right">Kinerja</th>
                <th className="py-2.5 px-3.5 text-right">Saldo dompet</th>
                <th className="py-2.5 px-3.5">Status siaga</th>
                <th className="py-2.5 px-3.5 text-right">Aksi</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#E7ECEA]">
              {filteredCleaners.length === 0 ? (
                <tr>
                  <td colSpan={7} className="py-10 text-center text-xs text-[#526360]">
                    Tidak ada mitra yang sesuai filter saat ini.
                  </td>
                </tr>
              ) : (
                filteredCleaners.map((c) => {
                  const verMeta = VERIFICATION_META[c.verificationStatus];
                  return (
                    <tr
                      key={c.id}
                      onClick={() => setSelectedCleanerId(c.id)}
                      className="hover:bg-[#F6F8F7]/80 transition-colors cursor-pointer"
                    >
                      <td className="py-3 px-3.5">
                        <div className="flex items-center gap-2.5">
                          <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded bg-[#EDF1EF] border border-[#DCE3E0] text-xs font-bold text-[#0F766E]">
                            {c.avatarInitials}
                          </span>
                          <div className="min-w-0">
                            <div className="font-semibold text-[#0F1D1B]">{c.name}</div>
                            <div className="text-[11px] text-[#526360] truncate max-w-[200px]">
                              {c.role}
                            </div>
                          </div>
                        </div>
                      </td>

                      <td className="py-3 px-3.5">
                        <div className="font-medium text-[#0F1D1B]">{c.zone}</div>
                        <div className="font-mono text-[11px] text-[#526360] mt-0.5">
                          {c.phoneNumber}
                        </div>
                      </td>

                      <td className="py-3 px-3.5">
                        <div className="flex flex-col gap-1">
                          <StatusPill label={verMeta.label} tone={verMeta.tone} />
                          <span className="text-[11px] text-[#526360]">
                            SKCK: {c.isVerifiedPoliceRecord ? 'Valid' : 'Belum'} / Sehat:{' '}
                            {c.isHealthCheckPassed ? 'Lulus' : 'Menunggu'}
                          </span>
                        </div>
                      </td>

                      <td className="py-3 px-3.5 text-right whitespace-nowrap">
                        <div className="font-mono font-semibold text-[#0F1D1B]">
                          {c.rating.toFixed(2)} ★ ({c.totalJobs} tugas)
                        </div>
                        <div className="text-[11px] text-[#526360]">
                          Selesai {c.completionRate}% • {c.experienceYears} thn
                        </div>
                      </td>

                      <td className="py-3 px-3.5 text-right whitespace-nowrap">
                        <div className="font-mono font-semibold text-[#0F1D1B]">
                          {formatRupiah(c.walletBalance)}
                        </div>
                        <div className="text-[11px] text-[#526360]">{c.bankAccount}</div>
                      </td>

                      <td
                        className="py-3 px-3.5 whitespace-nowrap"
                        onClick={(e) => e.stopPropagation()}
                      >
                        <button
                          type="button"
                          disabled={c.verificationStatus !== 'verified'}
                          onClick={() => onToggleDuty(c.id)}
                          className={`rounded border px-2.5 py-1 text-[11px] font-medium transition-colors disabled:opacity-50 ${
                            c.isOnDuty
                              ? 'border-[#BBF7D0] bg-[#ECFDF3] text-[#15803D]'
                              : 'border-[#DCE3E0] bg-[#F6F8F7] text-[#526360]'
                          }`}
                        >
                          {c.isOnDuty ? 'Siaga bertugas' : 'Off-duty'}
                        </button>
                      </td>

                      <td
                        className="py-3 px-3.5 text-right whitespace-nowrap"
                        onClick={(e) => e.stopPropagation()}
                      >
                        {c.verificationStatus === 'pending' ? (
                          <button
                            type="button"
                            onClick={() =>
                              onUpdateVerification(c.id, 'verified', {
                                skck: true,
                                health: true,
                              })
                            }
                            className="rounded bg-[#0F766E] hover:bg-[#115E59] px-2.5 py-1 text-[11px] font-semibold text-white"
                          >
                            Sahkan SKCK
                          </button>
                        ) : (
                          <button
                            type="button"
                            onClick={() => setSelectedCleanerId(c.id)}
                            className="rounded border border-[#DCE3E0] bg-white px-2.5 py-1 text-[11px] font-medium text-[#0F1D1B] hover:bg-[#F6F8F7]"
                          >
                            Inspeksi
                          </button>
                        )}
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Cleaner KYC & Profile Drawer */}
      <SlideDrawer
        open={Boolean(selectedCleaner)}
        onClose={() => setSelectedCleanerId(null)}
        title={selectedCleaner ? selectedCleaner.name : ''}
        subtitle={selectedCleaner ? `${selectedCleaner.role} • ${selectedCleaner.zone}` : undefined}
        badge={
          selectedCleaner && (
            <StatusPill
              label={VERIFICATION_META[selectedCleaner.verificationStatus].label}
              tone={VERIFICATION_META[selectedCleaner.verificationStatus].tone}
            />
          )
        }
        footer={
          selectedCleaner && (
            <>
              {selectedCleaner.verificationStatus !== 'suspended' ? (
                <button
                  type="button"
                  onClick={() => onUpdateVerification(selectedCleaner.id, 'suspended')}
                  className="inline-flex items-center gap-1 rounded border border-[#FECACA] bg-[#FEF2F2] px-3 py-1.5 text-xs font-medium text-[#B91C1C] hover:bg-[#FEE2E2]"
                >
                  <UserX className="h-3.5 w-3.5" />
                  Tangguhkan akun
                </button>
              ) : (
                <button
                  type="button"
                  onClick={() =>
                    onUpdateVerification(selectedCleaner.id, 'verified', {
                      skck: true,
                      health: true,
                    })
                  }
                  className="inline-flex items-center gap-1 rounded bg-[#0F766E] px-3 py-1.5 text-xs font-semibold text-white hover:bg-[#115E59]"
                >
                  <UserCheck className="h-3.5 w-3.5" />
                  Aktifkan kembali
                </button>
              )}
              <button
                type="button"
                onClick={() => setSelectedCleanerId(null)}
                className="rounded border border-[#DCE3E0] bg-white px-3.5 py-1.5 text-xs font-medium text-[#0F1D1B]"
              >
                Tutup
              </button>
            </>
          )
        }
      >
        {selectedCleaner && (
          <>
            <div className="space-y-2.5 border-b border-[#E7ECEA] pb-4 text-xs">
              <p className="font-semibold text-[#0F1D1B]">Checklist kelayakan KYC</p>
              <label className="flex items-center justify-between rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-2 cursor-pointer">
                <div>
                  <span className="font-medium text-[#0F1D1B] block">
                    SKCK Kepolisian masih berlaku
                  </span>
                  <span className="text-[11px] text-[#526360]">
                    Wajib diverifikasi sebelum menerima order di rumah pelanggan
                  </span>
                </div>
                <input
                  type="checkbox"
                  checked={selectedCleaner.isVerifiedPoliceRecord}
                  onChange={(e) =>
                    onUpdateVerification(
                      selectedCleaner.id,
                      selectedCleaner.verificationStatus,
                      { skck: e.target.checked }
                    )
                  }
                  className="h-4 w-4 accent-[#0F766E]"
                />
              </label>

              <label className="flex items-center justify-between rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-2 cursor-pointer">
                <div>
                  <span className="font-medium text-[#0F1D1B] block">
                    Surat keterangan sehat & bebas narkoba
                  </span>
                  <span className="text-[11px] text-[#526360]">
                    Pemeriksaan kesehatan berkala mitra lapangan
                  </span>
                </div>
                <input
                  type="checkbox"
                  checked={selectedCleaner.isHealthCheckPassed}
                  onChange={(e) =>
                    onUpdateVerification(
                      selectedCleaner.id,
                      selectedCleaner.verificationStatus,
                      { health: e.target.checked }
                    )
                  }
                  className="h-4 w-4 accent-[#0F766E]"
                />
              </label>

              {selectedCleaner.verificationStatus !== 'verified' && (
                <button
                  type="button"
                  onClick={() =>
                    onUpdateVerification(selectedCleaner.id, 'verified', {
                      skck: true,
                      health: true,
                    })
                  }
                  className="w-full inline-flex items-center justify-center gap-1.5 rounded bg-[#0F766E] hover:bg-[#115E59] px-3 py-2 text-xs font-semibold text-white"
                >
                  <ShieldCheck className="h-4 w-4" />
                  Sahkan sebagai mitra resmi
                </button>
              )}
            </div>

            <div className="space-y-2 border-b border-[#E7ECEA] pb-4 text-xs">
              <p className="font-semibold text-[#0F1D1B]">Kontak & rekening pencairan</p>
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <span className="text-[#526360] block">WhatsApp mitra</span>
                  <a
                    href={`https://wa.me/${sanitizeWhatsappNumber(selectedCleaner.phoneNumber)}`}
                    target="_blank"
                    rel="noreferrer"
                    className="inline-flex items-center gap-1 font-mono text-[#0F766E] hover:underline mt-0.5"
                  >
                    <span>{selectedCleaner.phoneNumber}</span>
                    <ExternalLink className="h-3 w-3" />
                  </a>
                </div>
                <div>
                  <span className="text-[#526360] block">Rekening tujuan</span>
                  <span className="font-mono font-medium text-[#0F1D1B] block mt-0.5">
                    {selectedCleaner.bankAccount}
                  </span>
                </div>
              </div>
              <div className="flex items-center justify-between rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-2 mt-2">
                <span className="text-[#526360]">Saldo dompet belum dicairkan</span>
                <span className="font-mono font-bold text-[#0F1D1B]">
                  {formatRupiah(selectedCleaner.walletBalance)}
                </span>
              </div>
            </div>

            <div className="grid grid-cols-3 gap-2 text-center text-xs">
              <div className="rounded border border-[#DCE3E0] bg-[#F6F8F7] p-2.5">
                <span className="text-[11px] text-[#526360] block">Rating</span>
                <span className="font-mono font-bold text-[#0F1D1B]">
                  {selectedCleaner.rating.toFixed(2)} ★
                </span>
              </div>
              <div className="rounded border border-[#DCE3E0] bg-[#F6F8F7] p-2.5">
                <span className="text-[11px] text-[#526360] block">Selesai</span>
                <span className="font-mono font-bold text-[#0F1D1B]">
                  {selectedCleaner.completionRate}%
                </span>
              </div>
              <div className="rounded border border-[#DCE3E0] bg-[#F6F8F7] p-2.5">
                <span className="text-[11px] text-[#526360] block">Total job</span>
                <span className="font-mono font-bold text-[#0F1D1B]">
                  {selectedCleaner.totalJobs}
                </span>
              </div>
            </div>
          </>
        )}
      </SlideDrawer>

      {/* Register Cleaner Modal */}
      {showRegisterModal && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-[#0F1D1B]/40 p-4"
          onClick={() => setShowRegisterModal(false)}
        >
          <div
            className="w-full max-w-md rounded-md border border-[#DCE3E0] bg-white p-5 shadow-xl space-y-4"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between border-b border-[#DCE3E0] pb-3">
              <h3 className="text-sm font-bold text-[#0F1D1B]">Registrasi mitra cleaner baru</h3>
              <button
                type="button"
                onClick={() => setShowRegisterModal(false)}
                className="text-xs text-[#526360] hover:text-[#0F1D1B]"
              >
                Tutup
              </button>
            </div>

            <form onSubmit={handleRegisterSubmit} className="space-y-3 text-xs">
              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">Nama lengkap mitra</label>
                <input
                  type="text"
                  required
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  placeholder="Contoh: Tri Wahyudi"
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>

              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">Email login Portal Mitra</label>
                <input
                  type="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="mitra@gmail.com (untuk masuk ke Portal Mitra)"
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>

              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">Spesialisasi layanan</label>
                <input
                  type="text"
                  required
                  value={role}
                  onChange={(e) => setRole(e.target.value)}
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>

              <div className="grid grid-cols-2 gap-2.5">
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Nomor WhatsApp</label>
                  <input
                    type="text"
                    required
                    value={phone}
                    onChange={(e) => setPhone(e.target.value)}
                    placeholder="+62 813-xxxx-xxxx"
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 font-mono focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Pengalaman (tahun)</label>
                  <input
                    type="number"
                    min={0}
                    max={25}
                    value={expYears}
                    onChange={(e) => setExpYears(Number(e.target.value))}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 font-mono focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
              </div>

              <div className="grid grid-cols-2 gap-2.5">
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Klaster utama</label>
                  <select
                    value={subCluster}
                    onChange={(e) => setSubCluster(e.target.value as DiyZone)}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1.5 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  >
                    {DIY_ZONES.map((z) => (
                      <option key={z} value={z}>
                        {z}
                      </option>
                    ))}
                  </select>
                </div>
                <div>
                  <label className="block font-medium text-[#0F1D1B] mb-1">Area domisili</label>
                  <input
                    type="text"
                    value={zoneDetail}
                    onChange={(e) => setZoneDetail(e.target.value)}
                    className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
              </div>

              <div>
                <label className="block font-medium text-[#0F1D1B] mb-1">
                  Rekening / DANA pencairan upah
                </label>
                <input
                  type="text"
                  value={bankAccount}
                  onChange={(e) => setBankAccount(e.target.value)}
                  placeholder="Contoh: BCA 8210-1234-56"
                  className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] px-3 py-1.5 font-mono focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>

              <div className="space-y-1.5 pt-1">
                <label className="flex items-center gap-2 text-[#0F1D1B]">
                  <input
                    type="checkbox"
                    checked={hasSkck}
                    onChange={(e) => setHasSkck(e.target.checked)}
                    className="accent-[#0F766E]"
                  />
                  <span>Berkas SKCK Kepolisian sudah diperiksa</span>
                </label>
                <label className="flex items-center gap-2 text-[#0F1D1B]">
                  <input
                    type="checkbox"
                    checked={hasHealth}
                    onChange={(e) => setHasHealth(e.target.checked)}
                    className="accent-[#0F766E]"
                  />
                  <span>Surat keterangan sehat & bebas narkoba valid</span>
                </label>
              </div>

              <div className="flex justify-end gap-2 pt-3 border-t border-[#DCE3E0]">
                <button
                  type="button"
                  onClick={() => setShowRegisterModal(false)}
                  className="rounded border border-[#DCE3E0] px-3 py-1.5 text-[#526360]"
                >
                  Batal
                </button>
                <button
                  type="submit"
                  className="inline-flex items-center gap-1.5 rounded bg-[#0F766E] hover:bg-[#115E59] px-4 py-1.5 font-semibold text-white"
                >
                  <CheckCircle2 className="h-3.5 w-3.5" />
                  Simpan mitra
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};

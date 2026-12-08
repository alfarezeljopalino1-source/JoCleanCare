import React, { useState } from 'react';
import {
  AlertCircle,
  ArrowRight,
  BadgeCheck,
  Check,
  ShieldCheck,
  Sparkles,
} from 'lucide-react';
import {
  ADMIN_EMAIL,
  DiyZoneKey,
  PartnerAccount,
  ZONE_OPTIONS,
  dispatchPartnerAction,
  findPartnerByIdentifier,
  formatPhoneE164Id,
  normalizePhoneDigits,
} from '../lib/partnerSync';

interface PartnerAuthGateProps {
  partners: PartnerAccount[];
  customerEmails: string[];
  isSyncConnected: boolean;
  onAuthenticated: (email: string) => void;
  onSnapshotUpdated: (snapshot: NonNullable<Awaited<ReturnType<typeof dispatchPartnerAction>>['snapshot']>) => void;
}

const SPECIALIZATIONS = [
  'Mitra General & Deep Clean',
  'Spesialis Kamar Mandi & Kerak',
  'Cuci AC, Kasur & Sofa',
  'Beres Kos & Pindahan',
];

export const PartnerAuthGate: React.FC<PartnerAuthGateProps> = ({
  partners,
  customerEmails,
  isSyncConnected,
  onAuthenticated,
  onSnapshotUpdated,
}) => {
  const [mode, setMode] = useState<'login' | 'register'>('login');
  const [step, setStep] = useState<1 | 2>(1);
  const [identifier, setIdentifier] = useState('');

  // GoPartner 2-step form state
  const [fullName, setFullName] = useState('');
  const [phone, setPhone] = useState('');
  const [email, setEmail] = useState('');
  const [subCluster, setSubCluster] = useState<DiyZoneKey>('sleman');
  const [zoneDetail, setZoneDetail] = useState('');
  const [specialization, setSpecialization] = useState(SPECIALIZATIONS[0]);
  const [experienceYears, setExperienceYears] = useState(1);

  const [ktpNumber, setKtpNumber] = useState('');
  const [bankAccount, setBankAccount] = useState('');
  const [hasSkckDoc, setHasSkckDoc] = useState(true);
  const [hasHealthDoc, setHasHealthDoc] = useState(true);
  const [agreeTerms, setAgreeTerms] = useState(true);

  const [submitting, setSubmitting] = useState(false);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);

  const handleLoginSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setErrorMsg(null);
    const clean = identifier.trim();
    if (!clean) {
      setErrorMsg('Masukkan Email atau Nomor HP (+62 / 08) yang terdaftar sebagai Mitra.');
      return;
    }
    const lower = clean.toLowerCase();
    if (lower === ADMIN_EMAIL) {
      const adminHint =
        typeof window !== 'undefined' &&
        (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1')
          ? 'http://localhost:5173'
          : `${window.location.origin}/admin`;
      setErrorMsg(`Email ini khusus Admin Utama. Buka Portal Admin di ${adminHint}.`);
      return;
    }

    const matched = findPartnerByIdentifier(partners, clean);
    if (!matched) {
      if (lower.includes('@') && customerEmails.includes(lower)) {
        setErrorMsg(
          'Akun ini terdaftar sebagai Customer. Untuk menjadi pekerja, silakan daftar lewat tab "Daftar Jadi Mitra".'
        );
        return;
      }
      setErrorMsg(
        'Akun Mitra belum ditemukan. Pastikan Admin sudah mendaftarkan email/HP Anda atau daftar mandiri lewat tab "Daftar Jadi Mitra".'
      );
      return;
    }

    onAuthenticated(matched.email || clean);
  };

  const handleAdvanceStep2 = (e: React.FormEvent) => {
    e.preventDefault();
    setErrorMsg(null);
    if (fullName.trim().length < 3) {
      setErrorMsg('Nama lengkap sesuai e-KTP minimal 3 karakter.');
      return;
    }
    if (normalizePhoneDigits(phone).length < 8) {
      setErrorMsg('Masukkan nomor WhatsApp aktif minimal 8 digit.');
      return;
    }
    const cleanEmail = email.trim().toLowerCase();
    if (!cleanEmail.includes('@')) {
      setErrorMsg('Masukkan alamat email aktif yang valid.');
      return;
    }
    if (cleanEmail === ADMIN_EMAIL) {
      setErrorMsg('Email Admin Utama tidak dapat didaftarkan sebagai Mitra.');
      return;
    }
    setStep(2);
  };

  const handleRegisterSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setErrorMsg(null);
    const ktpDigits = ktpNumber.replace(/\D/g, '');
    if (ktpDigits.length < 8) {
      setErrorMsg('Masukkan nomor NIK e-KTP yang valid (minimal 8 digit).');
      return;
    }
    if (bankAccount.trim().length < 5) {
      setErrorMsg('Isi bank/e-wallet dan nomor rekening payout penghasilan.');
      return;
    }
    if (!agreeTerms) {
      setErrorMsg('Setujui komitmen SOP layanan dan garansi 24 jam terlebih dahulu.');
      return;
    }

    setSubmitting(true);
    const res = await dispatchPartnerAction('REGISTER_PARTNER', {
      name: fullName.trim(),
      email: email.trim().toLowerCase(),
      phone: formatPhoneE164Id(phone),
      subCluster,
      zoneDetail: zoneDetail.trim(),
      specialization,
      experienceYears,
      ktpNumber: ktpDigits,
      bankAccount: bankAccount.trim(),
      hasSkckDoc,
      hasHealthDoc,
    });
    setSubmitting(false);

    if (!res.ok) {
      setErrorMsg(res.error || 'Gagal mengirim pendaftaran mitra.');
      return;
    }
    if (res.snapshot) {
      onSnapshotUpdated(res.snapshot);
    }
    onAuthenticated(email.trim().toLowerCase());
  };

  return (
    <div className="min-h-screen bg-[#F4F6F5] flex items-center justify-center p-4 lg:p-8">
      <div className="w-full max-w-4xl grid grid-cols-1 lg:grid-cols-12 rounded-xl border border-[#D9E2DF] bg-white overflow-hidden">
        {/* Left Briefing Panel (Editorial Field Context) */}
        <div className="lg:col-span-5 bg-[#0D3B36] text-white p-7 lg:p-8 flex flex-col justify-between">
          <div>
            <div className="flex items-center justify-between gap-2">
              <div className="flex items-center gap-2.5">
                <div className="h-9 w-9 rounded-lg bg-[#0F766E] border border-white/20 flex items-center justify-center">
                  <Sparkles className="h-4.5 w-4.5 text-[#5EEAD4]" />
                </div>
                <div>
                  <div className="text-sm font-extrabold tracking-tight">JoCleanCare Mitra</div>
                  <div className="text-[11px] text-[#99F6E4]">Portal Operasional Pekerja</div>
                </div>
              </div>
            </div>

            <h1 className="mt-7 text-2xl font-extrabold tracking-tight leading-snug">
              Kelola tugas bersih, status lapangan, dan pencairan saldo di satu meja kerja.
            </h1>
            <p className="mt-3 text-xs leading-relaxed text-[#CCFBF1]/85">
              Terhubung real-time dengan aplikasi Customer (<span className="font-mono">:8080</span>) dan Pusat Kontrol Admin (<span className="font-mono">:5173</span>). Setiap order masuk dan perubahan progres langsung tersinkron.
            </p>

            <div className="mt-7 space-y-3 text-xs">
              <div className="rounded-lg border border-white/15 bg-white/5 p-3">
                <div className="font-bold text-[#5EEAD4]">1. Pendaftaran Mandiri GoPartner</div>
                <p className="mt-1 text-[11px] text-white/80 leading-relaxed">
                  Daftar 2 langkah dari halaman ini. Berkas otomatis masuk antrean review Admin.
                </p>
              </div>
              <div className="rounded-lg border border-white/15 bg-white/5 p-3">
                <div className="font-bold text-[#5EEAD4]">2. ACC KYC Admin → Order Aktif</div>
                <p className="mt-1 text-[11px] text-white/80 leading-relaxed">
                  Begitu Admin mengesahkan SKCK &amp; surat sehat di Portal Admin, order terbuka otomatis sesuai klaster DIY Anda.
                </p>
              </div>
            </div>
          </div>

          <div className="mt-8 pt-4 border-t border-white/15 flex items-center justify-between text-[11px]">
            <span className="inline-flex items-center gap-1.5 text-white/85">
              <span
                className={`h-2 w-2 rounded-full ${
                  isSyncConnected ? 'bg-[#4ADE80]' : 'bg-[#FBBF24]'
                }`}
              />
              {isSyncConnected ? 'Sync 3 Portal Aktif (:4100)' : 'Menunggu Sync Server (:4100)'}
            </span>
            <span className="font-mono text-[#99F6E4]">85% Net Share</span>
          </div>
        </div>

        {/* Right Interactive Auth / Onboarding Form */}
        <div className="lg:col-span-7 p-6 lg:p-8 flex flex-col justify-center">
          <div className="grid grid-cols-2 rounded-lg bg-[#EEF2F0] p-1 border border-[#D9E2DF]">
            <button
              type="button"
              onClick={() => {
                setMode('login');
                setErrorMsg(null);
              }}
              className={`rounded-md py-2 text-xs font-bold transition-colors ${
                mode === 'login'
                  ? 'bg-white text-[#0F1D1B] border border-[#D9E2DF]'
                  : 'text-[#526360] hover:text-[#0F1D1B]'
              }`}
            >
              Masuk Mitra
            </button>
            <button
              type="button"
              onClick={() => {
                setMode('register');
                setStep(1);
                setErrorMsg(null);
              }}
              className={`rounded-md py-2 text-xs font-bold transition-colors ${
                mode === 'register'
                  ? 'bg-white text-[#0F1D1B] border border-[#D9E2DF]'
                  : 'text-[#526360] hover:text-[#0F1D1B]'
              }`}
            >
              Daftar Jadi Mitra
            </button>
          </div>

          {errorMsg && (
            <div className="mt-4 flex items-start gap-2 rounded-lg border border-[#FECACA] bg-[#FEF2F2] px-3 py-2.5 text-xs text-[#991B1B]">
              <AlertCircle className="h-4 w-4 shrink-0 mt-0.5 text-[#DC2626]" />
              <span>{errorMsg}</span>
            </div>
          )}

          {mode === 'login' ? (
            <form onSubmit={handleLoginSubmit} className="mt-6 space-y-4">
              <div>
                <h2 className="text-lg font-extrabold text-[#0F1D1B]">Masuk Portal Mitra</h2>
                <p className="text-xs text-[#526360] mt-0.5">
                  Gunakan Email atau Nomor WhatsApp (+62 / 08) yang sudah terdaftar.
                </p>
              </div>

              <div>
                <label className="block text-xs font-semibold text-[#0F1D1B] mb-1.5">
                  Email atau Nomor HP Terdaftar
                </label>
                <input
                  type="text"
                  value={identifier}
                  onChange={(e) => setIdentifier(e.target.value)}
                  placeholder="mitra.anda@gmail.com atau 0812xxxxxxxx"
                  className="w-full rounded-lg border border-[#D9E2DF] bg-[#F8FAFC] px-3.5 py-2.5 text-sm text-[#0F1D1B] focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>

              {partners.length > 0 && (
                <div className="rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] p-3">
                  <div className="text-[11px] font-semibold text-[#526360] mb-2">
                    Mitra terdaftar saat ini ({partners.length}) — klik cepat untuk uji:
                  </div>
                  <div className="flex flex-wrap gap-1.5">
                    {partners.slice(0, 5).map((p) => (
                      <button
                        key={p.id}
                        type="button"
                        onClick={() => setIdentifier(p.email || p.phoneNumber)}
                        className="inline-flex items-center gap-1.5 rounded border border-[#D9E2DF] bg-white px-2.5 py-1 text-[11px] font-medium text-[#0F1D1B] hover:border-[#0F766E]"
                      >
                        <span
                          className={`h-1.5 w-1.5 rounded-full ${
                            p.verificationStatus === 'verified'
                              ? 'bg-[#16A34A]'
                              : 'bg-[#D97706]'
                          }`}
                        />
                        {p.name}
                      </button>
                    ))}
                  </div>
                </div>
              )}

              <button
                type="submit"
                className="w-full inline-flex items-center justify-center gap-2 rounded-lg bg-[#0D3B36] hover:bg-[#0F766E] py-2.5 text-sm font-bold text-white transition-colors"
              >
                <span>Buka Meja Kerja Mitra</span>
                <ArrowRight className="h-4 w-4" />
              </button>
            </form>
          ) : step === 1 ? (
            <form onSubmit={handleAdvanceStep2} className="mt-5 space-y-3.5">
              <div className="flex items-center gap-2 text-xs">
                <span className="inline-flex items-center gap-1.5 rounded-md border border-[#0F766E] bg-[#F0FDFA] px-2.5 py-1 font-bold text-[#0F766E]">
                  <span className="h-4 w-4 rounded-full bg-[#0F766E] text-white text-[10px] inline-flex items-center justify-center">
                    1
                  </span>
                  Identitas &amp; Klaster
                </span>
                <span className="inline-flex items-center gap-1.5 rounded-md border border-[#D9E2DF] bg-[#F8FAFC] px-2.5 py-1 text-[#526360]">
                  2. Berkas KYC &amp; Payout
                </span>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block text-xs font-semibold text-[#0F1D1B] mb-1">
                    Nama Lengkap (sesuai e-KTP)
                  </label>
                  <input
                    type="text"
                    value={fullName}
                    onChange={(e) => setFullName(e.target.value)}
                    placeholder="Budi Santoso"
                    className="w-full rounded-lg border border-[#D9E2DF] bg-[#F8FAFC] px-3 py-2 text-xs focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
                <div>
                  <label className="block text-xs font-semibold text-[#0F1D1B] mb-1">
                    Nomor WhatsApp (+62)
                  </label>
                  <input
                    type="tel"
                    value={phone}
                    onChange={(e) => setPhone(e.target.value)}
                    placeholder="0812xxxxxxxx"
                    className="w-full rounded-lg border border-[#D9E2DF] bg-[#F8FAFC] px-3 py-2 text-xs font-mono focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
              </div>

              <div>
                <label className="block text-xs font-semibold text-[#0F1D1B] mb-1">
                  Email Login Portal Mitra
                </label>
                <input
                  type="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="mitra.anda@gmail.com"
                  className="w-full rounded-lg border border-[#D9E2DF] bg-[#F8FAFC] px-3 py-2 text-xs focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>

              <div>
                <label className="block text-xs font-semibold text-[#0F1D1B] mb-1.5">
                  Pilih Klaster Operasi Utama
                </label>
                <div className="grid grid-cols-2 gap-2">
                  {ZONE_OPTIONS.map((z) => {
                    const selected = subCluster === z.key;
                    return (
                      <button
                        key={z.key}
                        type="button"
                        onClick={() => setSubCluster(z.key)}
                        className={`text-left rounded-lg border px-3 py-2 transition-colors ${
                          selected
                            ? 'border-[#0F766E] bg-[#F0FDFA]'
                            : 'border-[#D9E2DF] bg-[#F8FAFC] hover:bg-white'
                        }`}
                      >
                        <div className="text-xs font-bold text-[#0F1D1B]">{z.label}</div>
                        <div className="text-[10.5px] text-[#526360] truncate">{z.hint}</div>
                      </button>
                    );
                  })}
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-3 gap-2.5">
                <div>
                  <label className="block text-xs font-semibold text-[#0F1D1B] mb-1">
                    Area Domisili
                  </label>
                  <input
                    type="text"
                    value={zoneDetail}
                    onChange={(e) => setZoneDetail(e.target.value)}
                    placeholder="Depok, Sleman"
                    className="w-full rounded-lg border border-[#D9E2DF] bg-[#F8FAFC] px-3 py-2 text-xs focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
                <div>
                  <label className="block text-xs font-semibold text-[#0F1D1B] mb-1">
                    Spesialisasi
                  </label>
                  <select
                    value={specialization}
                    onChange={(e) => setSpecialization(e.target.value)}
                    className="w-full rounded-lg border border-[#D9E2DF] bg-[#F8FAFC] px-2.5 py-2 text-xs focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  >
                    {SPECIALIZATIONS.map((s) => (
                      <option key={s} value={s}>
                        {s}
                      </option>
                    ))}
                  </select>
                </div>
                <div>
                  <label className="block text-xs font-semibold text-[#0F1D1B] mb-1">
                    Pengalaman (thn)
                  </label>
                  <input
                    type="number"
                    min={0}
                    max={30}
                    value={experienceYears}
                    onChange={(e) => setExperienceYears(Number(e.target.value))}
                    className="w-full rounded-lg border border-[#D9E2DF] bg-[#F8FAFC] px-3 py-2 text-xs font-mono focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
              </div>

              <button
                type="submit"
                className="w-full inline-flex items-center justify-center gap-2 rounded-lg bg-[#0D3B36] hover:bg-[#0F766E] py-2.5 text-xs font-bold text-white"
              >
                <span>Lanjut ke Berkas KYC (Tahap 2/2)</span>
                <ArrowRight className="h-4 w-4" />
              </button>
            </form>
          ) : (
            <form onSubmit={handleRegisterSubmit} className="mt-5 space-y-3.5">
              <div className="flex items-center gap-2 text-xs">
                <span className="inline-flex items-center gap-1.5 rounded-md border border-[#A7F3D0] bg-[#ECFDF5] px-2.5 py-1 font-semibold text-[#065F46]">
                  <Check className="h-3.5 w-3.5" />
                  1. Identitas Lengkap
                </span>
                <span className="inline-flex items-center gap-1.5 rounded-md border border-[#0F766E] bg-[#F0FDFA] px-2.5 py-1 font-bold text-[#0F766E]">
                  2. Berkas KYC &amp; Payout
                </span>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block text-xs font-semibold text-[#0F1D1B] mb-1">
                    Nomor NIK e-KTP (16 Digit)
                  </label>
                  <input
                    type="text"
                    value={ktpNumber}
                    onChange={(e) => setKtpNumber(e.target.value)}
                    placeholder="3404xxxxxxxxxxxx"
                    className="w-full rounded-lg border border-[#D9E2DF] bg-[#F8FAFC] px-3 py-2 text-xs font-mono focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
                <div>
                  <label className="block text-xs font-semibold text-[#0F1D1B] mb-1">
                    Bank / E-Wallet Payout
                  </label>
                  <input
                    type="text"
                    value={bankAccount}
                    onChange={(e) => setBankAccount(e.target.value)}
                    placeholder="BCA 8810xxxxxx a.n. Budi"
                    className="w-full rounded-lg border border-[#D9E2DF] bg-[#F8FAFC] px-3 py-2 text-xs focus:border-[#0F766E] focus:bg-white focus:outline-none"
                  />
                </div>
              </div>

              <div className="rounded-lg border border-[#D9E2DF] bg-[#F8FAFC] divide-y divide-[#E2E8F0] text-xs">
                <label className="flex items-center gap-2.5 px-3 py-2.5 cursor-pointer">
                  <input
                    type="checkbox"
                    checked={hasSkckDoc}
                    onChange={(e) => setHasSkckDoc(e.target.checked)}
                    className="h-4 w-4 accent-[#0F766E]"
                  />
                  <span className="font-medium text-[#0F1D1B]">
                    SKCK Kepolisian aktif siap diperiksa Admin
                  </span>
                </label>
                <label className="flex items-center gap-2.5 px-3 py-2.5 cursor-pointer">
                  <input
                    type="checkbox"
                    checked={hasHealthDoc}
                    onChange={(e) => setHasHealthDoc(e.target.checked)}
                    className="h-4 w-4 accent-[#0F766E]"
                  />
                  <span className="font-medium text-[#0F1D1B]">
                    Surat Keterangan Sehat siap diverifikasi
                  </span>
                </label>
                <label className="flex items-center gap-2.5 px-3 py-2.5 cursor-pointer">
                  <input
                    type="checkbox"
                    checked={agreeTerms}
                    onChange={(e) => setAgreeTerms(e.target.checked)}
                    className="h-4 w-4 accent-[#0F766E]"
                  />
                  <span className="font-medium text-[#0F1D1B]">
                    Patuh pada SOP &amp; garansi kebersihan 24 jam JoCleanCare
                  </span>
                </label>
              </div>

              <div className="flex items-start gap-2 rounded-lg border border-[#FDE68A] bg-[#FFFBEB] px-3 py-2.5 text-[11.5px] text-[#92400E]">
                <ShieldCheck className="h-4 w-4 shrink-0 mt-0.5 text-[#B45309]" />
                <span>
                  Setelah dikirim, pendaftaran langsung muncul di Portal Admin (<span className="font-mono">:5173</span> &amp; <span className="font-mono">:8080</span>) pada status <strong>Perlu Review KYC</strong>.
                </span>
              </div>

              <div className="flex items-center gap-2">
                <button
                  type="button"
                  onClick={() => setStep(1)}
                  className="rounded-lg border border-[#D9E2DF] px-4 py-2.5 text-xs font-semibold text-[#526360] hover:bg-[#F8FAFC]"
                >
                  Kembali
                </button>
                <button
                  type="submit"
                  disabled={submitting}
                  className="flex-1 inline-flex items-center justify-center gap-2 rounded-lg bg-[#0D3B36] hover:bg-[#0F766E] py-2.5 text-xs font-bold text-white disabled:opacity-60"
                >
                  <BadgeCheck className="h-4 w-4" />
                  <span>{submitting ? 'Mengirim Berkas...' : 'Kirim Pendaftaran Mitra'}</span>
                </button>
              </div>
            </form>
          )}
        </div>
      </div>
    </div>
  );
};

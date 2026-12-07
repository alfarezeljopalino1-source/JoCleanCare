import React, { useEffect, useRef, useState } from 'react';
import { Menu, Search, Sparkles, Clock, ShieldCheck, X } from 'lucide-react';
import { ActiveTab } from '../../types/admin';

const TAB_TITLES: Record<ActiveTab, { title: string; hint: string }> = {
  dispatch: {
    title: 'Live Dispatch & Antrean Order',
    hint: 'Penugasan mitra, intervensi status, dan garansi 24 jam',
  },
  fleet: {
    title: 'Armada & Verifikasi Mitra',
    hint: 'Review SKCK, surat sehat, status siaga, dan saldo mitra',
  },
  kos: {
    title: 'Portal B2B Juragan Kos',
    hint: 'Booking massal kamar kos dan tiket kerusakan lapangan',
  },
  customers: {
    title: 'Direktori Pelanggan & Tiket',
    hint: 'Riwayat order pelanggan, segmen akun, dan resolusi tiket bantuan',
  },
  finance: {
    title: 'Keuangan, Xendit & Payout Mitra',
    hint: 'Rekonsiliasi pembayaran, komisi 15%, dan pencairan dompet',
  },
  pricing: {
    title: 'Katalog Tarif, Kupon & JoCoins',
    hint: 'Sinkronisasi harga layanan, voucher promo, dan banner cuaca Sleman',
  },
  analytics: {
    title: 'Sains Data & Intelijensi Bisnis',
    hint: 'Unit economics, kesenjangan suplai klaster DIY, dan kohort retensi',
  },
  audit: {
    title: 'Audit Trail & Broadcast',
    hint: 'Rekam jejak intervensi admin dan pengiriman notifikasi tersegmen',
  },
};

interface TopNavProps {
  activeTab: ActiveTab;
  searchQuery: string;
  onSearchChange: (q: string) => void;
  onOpenMobileMenu: () => void;
  activeCleanersCount: number;
  totalCleanersCount: number;
  isSimulating: boolean;
  onToggleSimulation: () => void;
  isSyncConnected?: boolean;
}

export const AdminTopNav: React.FC<TopNavProps> = ({
  activeTab,
  searchQuery,
  onSearchChange,
  onOpenMobileMenu,
  activeCleanersCount,
  totalCleanersCount,
  isSimulating,
  onToggleSimulation,
  isSyncConnected = false,
}) => {
  const [timeStr, setTimeStr] = useState<string>('');
  const searchInputRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    const updateTime = () => {
      setTimeStr(
        `${new Date().toLocaleTimeString('id-ID', {
          hour: '2-digit',
          minute: '2-digit',
          second: '2-digit',
          hour12: false,
        })} WIB`
      );
    };
    updateTime();
    const timer = setInterval(updateTime, 1000);
    return () => clearInterval(timer);
  }, []);

  useEffect(() => {
    const handleSlashShortcut = (e: KeyboardEvent) => {
      const target = e.target as HTMLElement | null;
      const isTyping =
        target &&
        (target.tagName === 'INPUT' ||
          target.tagName === 'TEXTAREA' ||
          target.tagName === 'SELECT');
      if (e.key === '/' && !isTyping) {
        e.preventDefault();
        searchInputRef.current?.focus();
      }
    };
    window.addEventListener('keydown', handleSlashShortcut);
    return () => window.removeEventListener('keydown', handleSlashShortcut);
  }, []);

  const meta = TAB_TITLES[activeTab];

  return (
    <header className="sticky top-0 z-30 border-b border-[#DCE3E0] bg-white/95 backdrop-blur-sm px-4 lg:px-6">
      <div className="flex h-14 items-center justify-between gap-3">
        {/* Left: Mobile toggle + View title */}
        <div className="flex items-center gap-3 min-w-0">
          <button
            type="button"
            onClick={onOpenMobileMenu}
            aria-label="Buka navigasi"
            className="md:hidden rounded border border-[#DCE3E0] p-1.5 text-[#0F1D1B] hover:bg-[#F6F8F7]"
          >
            <Menu className="h-4 w-4" />
          </button>
          <div className="min-w-0">
            <h1 className="text-sm font-bold text-[#0F1D1B] truncate leading-tight">
              {meta.title}
            </h1>
            <p className="hidden sm:block text-[11px] text-[#526360] truncate leading-tight mt-0.5">
              {meta.hint}
            </p>
          </div>
        </div>

        {/* Center: Command Search */}
        <div className="hidden md:block flex-1 max-w-sm">
          <div className="relative">
            <Search className="pointer-events-none absolute left-2.5 top-1/2 -translate-y-1/2 h-3.5 w-3.5 text-[#647571]" />
            <input
              ref={searchInputRef}
              type="text"
              value={searchQuery}
              onChange={(e) => onSearchChange(e.target.value)}
              placeholder="Cari ID order, customer, mitra, atau kode..."
              aria-label="Pencarian cepat"
              className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] pl-8 pr-12 py-1.5 text-xs text-[#0F1D1B] placeholder-[#647571] transition-colors focus:border-[#0F766E] focus:bg-white focus:outline-none"
            />
            {searchQuery ? (
              <button
                type="button"
                onClick={() => onSearchChange('')}
                aria-label="Bersihkan pencarian"
                className="absolute right-2 top-1/2 -translate-y-1/2 text-[#526360] hover:text-[#0F1D1B]"
              >
                <X className="h-3.5 w-3.5" />
              </button>
            ) : (
              <kbd className="pointer-events-none absolute right-2 top-1/2 -translate-y-1/2 rounded border border-[#DCE3E0] bg-white px-1.5 py-0.5 font-mono text-[10px] text-[#647571]">
                /
              </kbd>
            )}
          </div>
        </div>

        {/* Right: Clock, Fleet ratio, Simulation & Operator */}
        <div className="flex items-center gap-2">
          <div className="hidden xl:flex items-center gap-1.5 rounded border border-[#DCE3E0] bg-[#F6F8F7] px-2.5 py-1 font-mono text-[11px] text-[#425350]">
            <Clock className="h-3 w-3 text-[#647571]" />
            <span>{timeStr || '00:00:00 WIB'}</span>
          </div>

          <div className="hidden lg:flex items-center gap-1.5 rounded border border-[#DCE3E0] bg-white px-2.5 py-1 text-[11px] text-[#0F1D1B]">
            <span
              className={`h-1.5 w-1.5 rounded-full ${
                isSyncConnected ? 'bg-[#16A34A]' : 'bg-[#D97706]'
              }`}
            />
            <span className="font-mono font-semibold">{activeCleanersCount}/{totalCleanersCount}</span>
            <span className="text-[#526360]">
              {isSyncConnected ? 'Sync 3 Portal' : 'Mode Lokal'}
            </span>
          </div>

          <button
            type="button"
            onClick={onToggleSimulation}
            className={`inline-flex items-center gap-1.5 rounded border px-2.5 py-1 text-xs font-medium transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#0F766E] ${
              isSimulating
                ? 'border-[#0F766E] bg-[#E6F3F1] text-[#0F766E]'
                : 'border-[#DCE3E0] bg-white text-[#425350] hover:bg-[#F6F8F7]'
            }`}
          >
            <Sparkles className="h-3.5 w-3.5" />
            <span className="hidden sm:inline">
              {isSimulating ? 'Simulasi Aktif' : 'Simulasi Order'}
            </span>
          </button>

          <div className="flex items-center gap-2 pl-2 border-l border-[#DCE3E0]">
            <div className="flex h-7 w-7 items-center justify-center rounded bg-[#0F1D1B] text-[11px] font-bold text-white">
              AJ
            </div>
            <div className="hidden lg:block leading-tight">
              <div className="flex items-center gap-1">
                <span className="text-xs font-semibold text-[#0F1D1B]">Alfarezel Jopalino</span>
                <ShieldCheck className="h-3.5 w-3.5 text-[#0F766E]" />
              </div>
              <span className="text-[10px] text-[#526360] block">Lead Data Science</span>
            </div>
          </div>
        </div>
      </div>
    </header>
  );
};

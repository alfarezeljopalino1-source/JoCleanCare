import React from 'react';
import {
  Radio,
  Users,
  Building2,
  MessageSquareText,
  Wallet,
  Tag,
  BarChart3,
  ShieldAlert,
  X,
} from 'lucide-react';
import { ActiveTab } from '../../types/admin';

interface SidebarProps {
  activeTab: ActiveTab;
  onTabChange: (tab: ActiveTab) => void;
  counts: {
    activeOrders: number;
    pendingMitra: number;
    pendingPayouts: number;
    openIncidents: number;
    openTickets: number;
  };
  mobileOpen: boolean;
  onCloseMobile: () => void;
}

interface NavItemConfig {
  id: ActiveTab;
  label: string;
  icon: React.FC<{ className?: string }>;
  badge?: string | number;
  badgeTone?: 'pine' | 'amber' | 'rose';
}

export const AdminSidebar: React.FC<SidebarProps> = ({
  activeTab,
  onTabChange,
  counts,
  mobileOpen,
  onCloseMobile,
}) => {
  const groups: { title: string; items: NavItemConfig[] }[] = [
    {
      title: 'Operasional',
      items: [
        {
          id: 'dispatch',
          label: 'Live Dispatch',
          icon: Radio,
          badge: counts.activeOrders > 0 ? counts.activeOrders : undefined,
          badgeTone: 'pine',
        },
        {
          id: 'fleet',
          label: 'Armada & KYC Mitra',
          icon: Users,
          badge: counts.pendingMitra > 0 ? counts.pendingMitra : undefined,
          badgeTone: 'amber',
        },
        {
          id: 'kos',
          label: 'Juragan Kos B2B',
          icon: Building2,
          badge: counts.openIncidents > 0 ? counts.openIncidents : undefined,
          badgeTone: 'rose',
        },
        {
          id: 'customers',
          label: 'Pelanggan & Tiket',
          icon: MessageSquareText,
          badge: counts.openTickets > 0 ? counts.openTickets : undefined,
          badgeTone: 'amber',
        },
      ],
    },
    {
      title: 'Keuangan & Katalog',
      items: [
        {
          id: 'finance',
          label: 'Keuangan & Payout',
          icon: Wallet,
          badge: counts.pendingPayouts > 0 ? counts.pendingPayouts : undefined,
          badgeTone: 'amber',
        },
        {
          id: 'pricing',
          label: 'Tarif, Promo & Koin',
          icon: Tag,
        },
      ],
    },
    {
      title: 'Inteligensi',
      items: [
        {
          id: 'analytics',
          label: 'Sains Data & BI',
          icon: BarChart3,
        },
        {
          id: 'audit',
          label: 'Audit & Broadcast',
          icon: ShieldAlert,
        },
      ],
    },
  ];

  const badgeClass = (tone?: 'pine' | 'amber' | 'rose') => {
    if (tone === 'rose') return 'bg-[#FEF2F2] text-[#B91C1C] border-[#FECACA]';
    if (tone === 'amber') return 'bg-[#FEF7EC] text-[#B45309] border-[#FDE68A]';
    return 'bg-[#E6F3F1] text-[#0F766E] border-[#BEE3DD]';
  };

  const renderRailContent = () => (
    <div className="flex h-full flex-col justify-between bg-[#EDF1EF] text-[#0F1D1B]">
      <div>
        {/* Brand Lockup */}
        <div className="flex h-14 items-center justify-between border-b border-[#DCE3E0] px-4">
          <div className="flex items-center gap-2.5">
            <div className="flex h-7 w-7 items-center justify-center rounded bg-[#0F766E] text-white font-bold text-sm">
              J
            </div>
            <div>
              <p className="text-sm font-bold tracking-tight leading-none">JoCleanCare</p>
              <p className="text-[11px] text-[#526360] leading-none mt-1">Pusat Operasi DIY</p>
            </div>
          </div>
          <button
            type="button"
            onClick={onCloseMobile}
            aria-label="Tutup menu"
            className="md:hidden rounded p-1 text-[#526360] hover:bg-white"
          >
            <X className="h-4 w-4" />
          </button>
        </div>

        {/* Navigation Groups */}
        <div className="px-2.5 py-3 space-y-4">
          {groups.map((group) => (
            <div key={group.title}>
              <p className="px-2.5 pb-1 text-[11px] font-medium text-[#647571]">
                {group.title}
              </p>
              <nav className="space-y-0.5" aria-label={group.title}>
                {group.items.map((item) => {
                  const Icon = item.icon;
                  const isActive = activeTab === item.id;
                  return (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => {
                        onTabChange(item.id);
                        onCloseMobile();
                      }}
                      className={`relative flex w-full items-center justify-between rounded px-2.5 py-2 text-left text-[13px] transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#0F766E] ${
                        isActive
                          ? 'bg-white font-semibold text-[#0F1D1B] border border-[#DCE3E0] shadow-[0_1px_2px_rgba(15,29,27,0.04)]'
                          : 'text-[#425350] hover:bg-white/60 hover:text-[#0F1D1B] border border-transparent'
                      }`}
                    >
                      {isActive && (
                        <span
                          aria-hidden="true"
                          className="absolute left-0 top-1.5 bottom-1.5 w-[3px] rounded-r bg-[#0F766E]"
                        />
                      )}
                      <span className="flex items-center gap-2.5 min-w-0">
                        <Icon
                          className={`h-4 w-4 shrink-0 ${
                            isActive ? 'text-[#0F766E]' : 'text-[#526360]'
                          }`}
                        />
                        <span className="truncate">{item.label}</span>
                      </span>
                      {item.badge !== undefined && (
                        <span
                          className={`ml-2 rounded border px-1.5 py-0.5 font-mono text-[10px] font-semibold leading-none ${badgeClass(
                            item.badgeTone
                          )}`}
                        >
                          {item.badge}
                        </span>
                      )}
                    </button>
                  );
                })}
              </nav>
            </div>
          ))}
        </div>
      </div>

      {/* Sync Footer */}
      <div className="border-t border-[#DCE3E0] px-4 py-3 text-[11px] text-[#526360] space-y-1.5">
        <div className="flex items-center justify-between">
          <span className="font-medium text-[#0F1D1B]">Skema Firestore</span>
          <span className="inline-flex items-center gap-1.5 font-mono text-[10px] text-[#0F766E]">
            <span className="h-1.5 w-1.5 rounded-full bg-[#16A34A]" />
            Siap Sync
          </span>
        </div>
        <p className="leading-relaxed">
          Mode lokal sandbox aktif. Seluruh mutasi langsung tercatat ke Audit Trail.
        </p>
      </div>
    </div>
  );

  return (
    <>
      <aside className="hidden md:block w-60 shrink-0 border-r border-[#DCE3E0] bg-[#EDF1EF]">
        <div className="sticky top-0 h-screen overflow-y-auto">{renderRailContent()}</div>
      </aside>

      {mobileOpen && (
        <div
          className="fixed inset-0 z-50 flex md:hidden bg-[#0F1D1B]/40"
          onClick={onCloseMobile}
        >
          <aside
            className="h-full w-64 border-r border-[#DCE3E0] bg-[#EDF1EF]"
            onClick={(e) => e.stopPropagation()}
          >
            {renderRailContent()}
          </aside>
        </div>
      )}
    </>
  );
};

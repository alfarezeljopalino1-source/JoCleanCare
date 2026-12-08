import { useCallback, useEffect, useMemo, useState } from 'react';
import { Search } from 'lucide-react';
import {
  ActiveBooking,
  ActiveTab,
  AqiBannerConfig,
  AuditLog,
  BookingStatus,
  CleanerProfile,
  CustomerAccount,
  DiyZone,
  KosBulkBooking,
  KosIncidentReport,
  PayoutRequest,
  PromoVoucher,
  RewardCatalogItem,
  ServicePricing,
  SupportTicket,
  VerificationStatus,
  WarrantyStatus,
} from './types/admin';
import {
  initialAqiConfig,
  initialAuditLogs,
  initialBookings,
  initialCleaners,
  initialCustomers,
  initialKosBulkOrders,
  initialKosIncidents,
  initialPayouts,
  initialRewards,
  initialServices,
  initialSupportTickets,
  initialVouchers,
} from './data/mockAdminData';
import { formatRupiah, formatWibNow } from './lib/format';
import {
  dispatchSyncAction,
  mapRawStateToAdmin,
  SYNC_SERVER_URL,
  SyncedAdminSnapshot,
  toCanonicalIncidentStatus,
  toCanonicalZone,
} from './lib/syncClient';
import { AdminSidebar } from './components/layout/AdminSidebar';
import { AdminTopNav } from './components/layout/AdminTopNav';
import { ToastBar, ToastNotice } from './components/common/ToastBar';
import { LiveDispatchTab } from './components/tabs/LiveDispatchTab';
import { FleetTab } from './components/tabs/FleetTab';
import { JuraganKosTab } from './components/tabs/JuraganKosTab';
import { CustomersTab } from './components/tabs/CustomersTab';
import { FinanceTab } from './components/tabs/FinanceTab';
import { PricingTab } from './components/tabs/PricingTab';
import { AnalyticsTab } from './components/tabs/AnalyticsTab';
import { AuditTab } from './components/tabs/AuditTab';

const SIMULATED_ADDRESSES: { zone: DiyZone; address: string; customer: string; service: string; price: number }[] = [
  {
    zone: 'Sleman',
    address: 'Jl. Pogung Baru Blok D-11, Sinduadi, Mlati, Sleman',
    customer: 'Naufal Firdaus (Mahasiswa UGM)',
    service: 'Pembersihan Kamar Kos',
    price: 45000,
  },
  {
    zone: 'Kota Yogyakarta',
    address: 'Jl. Suroto No. 14, Kotabaru, Gondokusuman, Yogyakarta',
    customer: 'Klinik Gigi Senyum Sehat',
    service: 'Deep Cleaning Ekstra Higienis',
    price: 220000,
  },
  {
    zone: 'Bantul',
    address: 'Jl. Parangtritis KM 6.5, Panggungharjo, Sewon, Bantul',
    customer: 'Ibu Sari Wulandari',
    service: 'Cuci AC & Alat Elektronik Rumah',
    price: 130000,
  },
];

export function App() {
  const [activeTab, setActiveTab] = useState<ActiveTab>('dispatch');
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const [searchQuery, setSearchQuery] = useState('');
  const [isSimulating, setIsSimulating] = useState(false);

  const [bookings, setBookings] = useState<ActiveBooking[]>(initialBookings);
  const [cleaners, setCleaners] = useState<CleanerProfile[]>(initialCleaners);
  const [services, setServices] = useState<ServicePricing[]>(initialServices);
  const [vouchers, setVouchers] = useState<PromoVoucher[]>(initialVouchers);
  const [rewards, setRewards] = useState<RewardCatalogItem[]>(initialRewards);
  const [aqiConfig, setAqiConfig] = useState<AqiBannerConfig>(initialAqiConfig);
  const [payouts, setPayouts] = useState<PayoutRequest[]>(initialPayouts);
  const [bulkOrders, setBulkOrders] = useState<KosBulkBooking[]>(initialKosBulkOrders);
  const [incidents, setIncidents] = useState<KosIncidentReport[]>(initialKosIncidents);
  const [customers, setCustomers] = useState<CustomerAccount[]>(initialCustomers);
  const [tickets, setTickets] = useState<SupportTicket[]>(initialSupportTickets);
  const [auditLogs, setAuditLogs] = useState<AuditLog[]>(initialAuditLogs);
  const [notices, setNotices] = useState<ToastNotice[]>([]);
  const [isSyncConnected, setIsSyncConnected] = useState(false);

  const applySyncedSnapshot = useCallback((snap: SyncedAdminSnapshot) => {
    setBookings(snap.bookings);
    setCleaners(snap.cleaners);
    setServices(snap.services);
    setVouchers(snap.vouchers);
    setRewards(snap.rewards);
    setAqiConfig(snap.aqiConfig);
    setPayouts(snap.payouts);
    setBulkOrders(snap.bulkOrders);
    setIncidents(snap.incidents);
    setCustomers(snap.customers);
    setTickets(snap.tickets);
    setAuditLogs(snap.auditLogs);
  }, []);

  useEffect(() => {
    let active = true;
    let evtSource: EventSource | null = null;
    let pollTimer: number | null = null;
    const isLocal =
      window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1';

    const fetchState = async () => {
      try {
        const res = await fetch(`${SYNC_SERVER_URL}/api/state`);
        if (res.ok && active) {
          const raw = await res.json();
          applySyncedSnapshot(mapRawStateToAdmin(raw));
          setIsSyncConnected(true);
        }
      } catch {
        if (active) setIsSyncConnected(false);
      }
    };
    fetchState();

    if (isLocal) {
      try {
        evtSource = new EventSource(`${SYNC_SERVER_URL}/api/events`);
        evtSource.addEventListener('state', (ev) => {
          if (!active) return;
          try {
            const raw = JSON.parse((ev as MessageEvent).data);
            applySyncedSnapshot(mapRawStateToAdmin(raw));
            setIsSyncConnected(true);
          } catch {
            // ignore malformed payload
          }
        });
        evtSource.onerror = () => {
          if (active) setIsSyncConnected(false);
        };
      } catch {
        if (active) setIsSyncConnected(false);
      }
    } else {
      pollTimer = window.setInterval(fetchState, 3500);
    }

    return () => {
      active = false;
      evtSource?.close();
      if (pollTimer !== null) window.clearInterval(pollTimer);
    };
  }, [applySyncedSnapshot]);

  const sendActionToSync = useCallback(
    async (type: string, payload: Record<string, any>) => {
      const snap = await dispatchSyncAction(type, payload);
      if (snap) {
        applySyncedSnapshot(snap);
        setIsSyncConnected(true);
      }
    },
    [applySyncedSnapshot]
  );

  const pushToast = useCallback((message: string, tone: 'success' | 'warning' = 'success') => {
    const id = `toast-${Date.now()}-${Math.random().toString(36).slice(2, 6)}`;
    setNotices((prev) => [...prev.slice(-2), { id, message, tone }]);
    setTimeout(() => {
      setNotices((prev) => prev.filter((item) => item.id !== id));
    }, 3600);
  }, []);

  const appendAudit = useCallback(
    (action: string, targetId: string, details: string, level: AuditLog['level'] = 'info') => {
      const entry: AuditLog = {
        id: `log-${Date.now().toString().slice(-5)}`,
        timestamp: formatWibNow(),
        adminName: 'Alfarezel Jopalino',
        action,
        targetId,
        details,
        level,
      };
      setAuditLogs((prev) => [entry, ...prev]);
    },
    []
  );

  // Simulated incoming order stream
  useEffect(() => {
    if (!isSimulating) return;
    const interval = setInterval(() => {
      const sample =
        SIMULATED_ADDRESSES[Math.floor(Math.random() * SIMULATED_ADDRESSES.length)];
      const orderId = `JCC-2026-${Math.floor(8810 + Math.random() * 180)}`;
      const incoming: ActiveBooking = {
        orderId,
        customerName: sample.customer,
        customerPhone: '+62 812-3344-9900',
        serviceTitle: sample.service,
        propertyLabel: 'Order masuk via Flutter App',
        scheduleTime: 'Hari ini, segera',
        address: sample.address,
        zone: sample.zone,
        status: 'confirmed',
        totalPrice: sample.price,
        paymentMethod: 'Xendit QRIS',
        paymentStatus: 'paid',
        xenditRef: `XND-INV-${Math.floor(100000 + Math.random() * 899999)}`,
        createdAt: formatWibNow(),
        warrantyStatus: 'none',
      };
      setBookings((prev) => [incoming, ...prev]);
      appendAudit(
        'LIVE_ORDER_INGESTED',
        orderId,
        `Order simulasi baru masuk di wilayah ${sample.zone} (${formatRupiah(sample.price)}).`
      );
      pushToast(`Order baru ${orderId} masuk dari ${sample.zone}.`);
    }, 8000);
    return () => clearInterval(interval);
  }, [isSimulating, appendAudit, pushToast]);

  const counts = useMemo(
    () => ({
      activeOrders: bookings.filter((b) => b.status !== 'completed' && b.status !== 'cancelled').length,
      pendingMitra: cleaners.filter((c) => c.verificationStatus === 'pending').length,
      pendingPayouts: payouts.filter((p) => p.status === 'pending').length,
      openIncidents: incidents.filter((i) => i.status !== 'Selesai Diganti').length,
      openTickets: tickets.filter((t) => t.status !== 'resolved').length,
      activeCleaners: cleaners.filter((c) => c.verificationStatus === 'verified' && c.isOnDuty).length,
    }),
    [bookings, cleaners, payouts, incidents, tickets]
  );

  // Handlers: Live Dispatch
  const handleUpdateBookingStatus = (orderId: string, newStatus: BookingStatus) => {
    setBookings((prev) =>
      prev.map((b) =>
        b.orderId === orderId
          ? {
              ...b,
              status: newStatus,
              inspectionPassed: newStatus === 'completed' ? true : b.inspectionPassed,
            }
          : b
      )
    );
    appendAudit(
      'DISPATCH_STATUS_OVERRIDE',
      orderId,
      `Status order diubah manual menjadi ${newStatus}.`,
      newStatus === 'cancelled' ? 'warning' : 'info'
    );
    pushToast(`Status ${orderId} diperbarui ke ${newStatus}.`);
    void sendActionToSync('UPDATE_ORDER_STATUS', {
      orderId,
      status: newStatus,
      actor: 'Admin Portal',
    });
  };

  const handleAssignCleaner = (orderId: string, cleanerId: string) => {
    const chosen = cleaners.find((c) => c.id === cleanerId);
    if (!chosen) return;
    setBookings((prev) =>
      prev.map((b) =>
        b.orderId === orderId
          ? {
              ...b,
              cleanerId: chosen.id,
              cleanerName: chosen.name,
              cleanerAvatar: chosen.avatarInitials,
            }
          : b
      )
    );
    appendAudit(
      'DISPATCH_ASSIGN_CLEANER',
      orderId,
      `Mitra ${chosen.name} (${chosen.subCluster}) ditugaskan ke order.`
    );
    pushToast(`${chosen.name} ditugaskan ke ${orderId}.`);
    void sendActionToSync('ASSIGN_CLEANER', { orderId, cleanerId });
  };

  const handleCreateBooking = (draft: Partial<ActiveBooking>) => {
    const orderId = `JCC-2026-${Math.floor(8900 + Math.random() * 99)}`;
    const created: ActiveBooking = {
      orderId,
      customerName: draft.customerName || 'Pelanggan Baru',
      customerPhone: draft.customerPhone || '+62 812-0000-0000',
      serviceTitle: draft.serviceTitle || 'Pembersihan Kamar Kos',
      propertyLabel: draft.propertyLabel || 'Input operator admin',
      scheduleTime: draft.scheduleTime || 'Hari ini, segera',
      address: draft.address || 'Sleman, DIY',
      zone: draft.zone || 'Sleman',
      cleanerId: draft.cleanerId,
      cleanerName: draft.cleanerName,
      cleanerAvatar: draft.cleanerAvatar,
      status: 'confirmed',
      totalPrice: draft.totalPrice || 85000,
      paymentMethod: draft.paymentMethod || 'Xendit QRIS',
      paymentStatus: draft.paymentStatus || 'paid',
      xenditRef: `XND-MAN-${Date.now().toString().slice(-6)}`,
      createdAt: formatWibNow(),
      warrantyStatus: 'none',
    };
    setBookings((prev) => [created, ...prev]);
    appendAudit(
      'MANUAL_ORDER_CREATED',
      orderId,
      `Order instan diterbitkan untuk ${created.customerName} (${formatRupiah(created.totalPrice)}).`
    );
    pushToast(`Order ${orderId} diterbitkan.`);
    void sendActionToSync('CREATE_BOOKING', {
      orderId,
      customerName: created.customerName,
      customerPhone: created.customerPhone,
      serviceTitle: created.serviceTitle,
      propertyLabel: created.propertyLabel,
      scheduleTime: created.scheduleTime,
      address: created.address,
      zone: toCanonicalZone(created.zone),
      cleanerId: created.cleanerId,
      totalPrice: created.totalPrice,
      paymentMethod: created.paymentMethod,
    });
  };

  const handleResolveWarranty = (orderId: string, resolution: WarrantyStatus) => {
    setBookings((prev) =>
      prev.map((b) =>
        b.orderId === orderId
          ? {
              ...b,
              warrantyStatus: resolution,
              paymentStatus: resolution === 'refunded' ? 'refunded' : b.paymentStatus,
              status: resolution === 'reclean' ? 'confirmed' : b.status,
            }
          : b
      )
    );
    appendAudit(
      'WARRANTY_RESOLUTION',
      orderId,
      resolution === 'reclean'
        ? 'Penjadwalan ulang gratis (re-clean) disetujui untuk klaim garansi 24 jam.'
        : 'Refund penuh disetujui untuk klaim garansi 24 jam.',
      resolution === 'refunded' ? 'security' : 'warning'
    );
    pushToast(
      resolution === 'reclean'
        ? `Re-clean gratis dijadwalkan untuk ${orderId}.`
        : `Refund penuh diproses untuk ${orderId}.`
    );
    void sendActionToSync('RESOLVE_WARRANTY', { orderId, resolution });
  };

  // Handlers: Fleet
  const handleToggleCleanerDuty = (cleanerId: string) => {
    const target = cleaners.find((c) => c.id === cleanerId);
    if (!target) return;
    setCleaners((prev) =>
      prev.map((c) => (c.id === cleanerId ? { ...c, isOnDuty: !c.isOnDuty } : c))
    );
    appendAudit(
      'CLEANER_DUTY_TOGGLED',
      cleanerId,
      `${target.name} diubah status menjadi ${!target.isOnDuty ? 'Siaga' : 'Off-duty'}.`
    );
    void sendActionToSync('TOGGLE_DUTY', { cleanerId, actor: 'Admin Portal' });
  };

  const handleUpdateCleanerVerification = (
    cleanerId: string,
    status: VerificationStatus,
    flags?: { skck?: boolean; health?: boolean }
  ) => {
    const target = cleaners.find((c) => c.id === cleanerId);
    if (!target) return;
    setCleaners((prev) =>
      prev.map((c) =>
        c.id === cleanerId
          ? {
              ...c,
              verificationStatus: status,
              isOnDuty: status === 'suspended' ? false : status === 'verified' ? true : c.isOnDuty,
              isVerifiedPoliceRecord: flags?.skck ?? c.isVerifiedPoliceRecord,
              isHealthCheckPassed: flags?.health ?? c.isHealthCheckPassed,
            }
          : c
      )
    );
    appendAudit(
      status === 'suspended' ? 'CLEANER_SUSPENDED' : 'VERIFY_CLEANER_KYC',
      `${cleanerId} (${target.name})`,
      `Status verifikasi diubah ke ${status}.`,
      status === 'suspended' ? 'security' : 'info'
    );
    pushToast(`Status KYC ${target.name} diperbarui.`);
    void sendActionToSync('UPDATE_VERIFICATION', {
      cleanerId,
      status,
      skck: flags?.skck,
      health: flags?.health,
    });
  };

  const handleRegisterCleaner = (cleaner: CleanerProfile) => {
    setCleaners((prev) => [cleaner, ...prev]);
    appendAudit(
      'CLEANER_REGISTERED',
      cleaner.id,
      `Mitra baru ${cleaner.name} didaftarkan pada klaster ${cleaner.subCluster}.`
    );
    pushToast(`Mitra ${cleaner.name} berhasil didaftarkan.`);
    void sendActionToSync('REGISTER_CLEANER', {
      id: cleaner.id,
      name: cleaner.name,
      email: cleaner.email || '',
      role: cleaner.role,
      phoneNumber: cleaner.phoneNumber,
      subCluster: toCanonicalZone(cleaner.subCluster),
      zoneDetail: cleaner.zone,
      bankAccount: cleaner.bankAccount,
      experienceYears: cleaner.experienceYears,
      hasSkck: cleaner.isVerifiedPoliceRecord,
      hasHealth: cleaner.isHealthCheckPassed,
      verificationStatus: cleaner.verificationStatus,
    });
  };

  // Handlers: Juragan Kos B2B
  const handleUpdateBulkStatus = (
    id: string,
    status: KosBulkBooking['status'],
    assignedCleaners?: number
  ) => {
    setBulkOrders((prev) =>
      prev.map((b) =>
        b.id === id
          ? { ...b, status, assignedCleaners: assignedCleaners ?? b.assignedCleaners }
          : b
      )
    );
    appendAudit('B2B_BULK_STATUS_UPDATED', id, `Booking massal kos diubah ke status ${status}.`);
    pushToast(`Status kontrak ${id} diperbarui.`);
    void sendActionToSync('UPDATE_BULK_ORDER', { id, status, assignedCleaners });
  };

  const handleCreateBulkOrder = (order: KosBulkBooking) => {
    setBulkOrders((prev) => [order, ...prev]);
    appendAudit(
      'B2B_BULK_CREATED',
      order.id,
      `Kontrak massal ${order.roomCount} kamar di ${order.propertyName} (${formatRupiah(order.netTotal)}).`
    );
    pushToast(`Kontrak ${order.id} disimpan & dijadwalkan.`);
    void sendActionToSync('CREATE_BULK_ORDER', {
      id: order.id,
      propertyName: order.propertyName,
      ownerName: order.ownerName,
      ownerPhone: order.ownerPhone,
      zone: toCanonicalZone(order.zone),
      roomCount: order.roomCount,
      turnoverDate: order.turnoverDate,
    });
  };

  const handleUpdateIncident = (
    id: string,
    status: KosIncidentReport['status'],
    technician?: string
  ) => {
    setIncidents((prev) =>
      prev.map((inc) =>
        inc.id === id ? { ...inc, status, assignedTechnician: technician } : inc
      )
    );
    appendAudit('KOS_INCIDENT_UPDATED', id, `Tiket kerusakan diubah ke ${status}.`);
    pushToast(`Tiket kerusakan ${id}: ${status}.`);
    void sendActionToSync('UPDATE_INCIDENT', {
      id,
      status: toCanonicalIncidentStatus(status),
      assignedTechnician: technician,
    });
  };

  // Handlers: Customers & Tickets
  const handleToggleCustomerStatus = (uid: string) => {
    const cust = customers.find((c) => c.uid === uid);
    if (!cust) return;
    const nextStatus = cust.accountStatus === 'active' ? 'restricted' : 'active';
    setCustomers((prev) =>
      prev.map((c) => (c.uid === uid ? { ...c, accountStatus: nextStatus } : c))
    );
    appendAudit(
      'CUSTOMER_STATUS_UPDATED',
      uid,
      `Akun ${cust.fullName} diubah menjadi ${nextStatus}.`,
      nextStatus === 'restricted' ? 'security' : 'info'
    );
    pushToast(`Status akun ${cust.fullName}: ${nextStatus}.`);
    void sendActionToSync('TOGGLE_CUSTOMER_STATUS', { uid });
  };

  const handleReplyTicket = (ticketId: string, reply: string, resolve: boolean) => {
    setTickets((prev) =>
      prev.map((t) =>
        t.id === ticketId
          ? { ...t, adminReply: reply, status: resolve ? 'resolved' : 'replied', updatedAt: 'Baru saja' }
          : t
      )
    );
    appendAudit(
      resolve ? 'SUPPORT_TICKET_RESOLVED' : 'SUPPORT_TICKET_REPLIED',
      ticketId,
      `Respon admin: "${reply}"`
    );
    pushToast(resolve ? `Tiket ${ticketId} ditandai selesai.` : `Balasan dikirim ke ${ticketId}.`);
    void sendActionToSync('REPLY_TICKET', { ticketId, reply, resolve });
  };

  // Handlers: Finance & Payouts
  const handleDecidePayout = (payoutId: string, decision: 'approved' | 'rejected') => {
    const payout = payouts.find((p) => p.id === payoutId);
    if (!payout) return;
    setPayouts((prev) =>
      prev.map((p) => (p.id === payoutId ? { ...p, status: decision } : p))
    );
    if (decision === 'approved') {
      setCleaners((prev) =>
        prev.map((c) =>
          c.id === payout.cleanerId
            ? { ...c, walletBalance: Math.max(0, c.walletBalance - payout.grossAmount) }
            : c
        )
      );
    }
    appendAudit(
      decision === 'approved' ? 'PAYOUT_APPROVED' : 'PAYOUT_REJECTED',
      payoutId,
      `${decision === 'approved' ? 'Transfer bersih disetujui' : 'Pengajuan ditolak'} untuk ${payout.cleanerName} (${formatRupiah(payout.netAmount)}).`,
      'security'
    );
    pushToast(
      decision === 'approved'
        ? `Transfer ${formatRupiah(payout.netAmount)} ke ${payout.cleanerName} disetujui.`
        : `Pengajuan pencairan ${payoutId} ditolak.`,
      decision === 'approved' ? 'success' : 'warning'
    );
    void sendActionToSync('DECIDE_PAYOUT', { payoutId, decision });
  };

  const handleRefundBooking = (orderId: string) => {
    setBookings((prev) =>
      prev.map((b) =>
        b.orderId === orderId ? { ...b, paymentStatus: 'refunded', warrantyStatus: 'refunded' } : b
      )
    );
    appendAudit(
      'XENDIT_REFUND_EXECUTED',
      orderId,
      'Pengembalian dana transaksi diteruskan ke kanal pembayaran asal.',
      'security'
    );
    pushToast(`Refund untuk order ${orderId} diproses.`, 'warning');
    void sendActionToSync('REFUND_BOOKING', { orderId });
  };

  // Handlers: Pricing, Promo, Rewards & AQI
  const handleCreateService = (draft: Omit<ServicePricing, 'id' | 'isActive'>) => {
    const id = `srv-${Date.now().toString().slice(-5)}`;
    const created: ServicePricing = {
      id,
      title: draft.title,
      category: draft.category,
      basePrice: draft.basePrice,
      priceUnit: draft.priceUnit,
      estimatedHours: draft.estimatedHours,
      isActive: true,
    };
    setServices((prev) => [...prev, created]);
    appendAudit(
      'SERVICE_CREATED',
      id,
      `Layanan baru "${draft.title}" (${formatRupiah(draft.basePrice)}) ditambahkan.`
    );
    pushToast(`Layanan "${draft.title}" ditambahkan.`);
    void sendActionToSync('CREATE_SERVICE', draft);
  };

  const handleUpdateService = (id: string, basePrice: number, isActive: boolean) => {
    setServices((prev) =>
      prev.map((s) => (s.id === id ? { ...s, basePrice, isActive } : s))
    );
    appendAudit(
      'SERVICE_PRICING_UPDATED',
      id,
      `Tarif pokok diperbarui ke ${formatRupiah(basePrice)} (${isActive ? 'aktif' : 'nonaktif'}).`
    );
    pushToast('Katalog tarif layanan diperbarui.');
    void sendActionToSync('UPDATE_SERVICE', { id, basePrice, isActive });
  };

  const handleToggleVoucher = (id: string) => {
    const target = vouchers.find((v) => v.id === id);
    if (!target) return;
    setVouchers((prev) =>
      prev.map((v) => (v.id === id ? { ...v, isActive: !v.isActive } : v))
    );
    appendAudit(
      'VOUCHER_STATUS_TOGGLED',
      target.code,
      `Kode promo ${target.code} ${!target.isActive ? 'diaktifkan' : 'dinonaktifkan'}.`
    );
    void sendActionToSync('TOGGLE_VOUCHER', { id });
  };

  const handleCreateVoucher = (voucher: PromoVoucher) => {
    setVouchers((prev) => [voucher, ...prev]);
    appendAudit(
      'VOUCHER_CREATED',
      voucher.code,
      `Kupon baru ${voucher.code} diterbitkan untuk ${voucher.targetSegment}.`
    );
    pushToast(`Kupon ${voucher.code} aktif.`);
    void sendActionToSync('CREATE_VOUCHER', {
      id: voucher.id,
      code: voucher.code,
      title: voucher.title,
      isPercentage: voucher.discountType === 'percentage',
      discountValue: voucher.discountValue,
      minOrder: voucher.minOrder,
      usageLimit: voucher.usageLimit,
      expiresAt: voucher.expiresAt,
      targetSegment: voucher.targetSegment,
      targetCustomerEmail: voucher.targetCustomerEmail,
    });
  };

  const handleToggleReward = (id: string) => {
    setRewards((prev) =>
      prev.map((r) => (r.id === id ? { ...r, isActive: !r.isActive } : r))
    );
    appendAudit('JOCOINS_REWARD_TOGGLED', id, 'Status item katalog JoCoins diperbarui.');
    void sendActionToSync('TOGGLE_REWARD', { id });
  };

  const handleUpdateAqiConfig = (next: AqiBannerConfig) => {
    setAqiConfig(next);
    appendAudit(
      'AQI_BANNER_UPDATED',
      next.zoneLabel,
      `Banner AQI (${next.aqiScore}, kelembaban ${next.humidityPct}%) disimpan.`
    );
    pushToast('Pengaturan banner cuaca & AQI Sleman disimpan.');
    void sendActionToSync('UPDATE_AQI', next as Record<string, any>);
  };

  // Handler: Broadcast
  const handleSendBroadcast = (segment: string, title: string, body: string) => {
    appendAudit(
      'FCM_BROADCAST_SENT',
      segment,
      `Push notif "${title}" — "${body}" dikirim ke ${segment}.`
    );
    pushToast(`Notifikasi dikirim ke segmen ${segment}.`);
    void sendActionToSync('BROADCAST', { segment, title, body });
  };

  return (
    <div className="min-h-screen flex bg-[#F6F8F7] text-[#0F1D1B]">
      <AdminSidebar
        activeTab={activeTab}
        onTabChange={setActiveTab}
        counts={{
          activeOrders: counts.activeOrders,
          pendingMitra: counts.pendingMitra,
          pendingPayouts: counts.pendingPayouts,
          openIncidents: counts.openIncidents,
          openTickets: counts.openTickets,
        }}
        mobileOpen={mobileMenuOpen}
        onCloseMobile={() => setMobileMenuOpen(false)}
      />

      <div className="flex-1 flex flex-col min-w-0">
        <AdminTopNav
          activeTab={activeTab}
          searchQuery={searchQuery}
          onSearchChange={setSearchQuery}
          onOpenMobileMenu={() => setMobileMenuOpen(true)}
          activeCleanersCount={counts.activeCleaners}
          totalCleanersCount={cleaners.length}
          isSimulating={isSimulating}
          isSyncConnected={isSyncConnected}
          onToggleSimulation={() => {
            const nextSim = !isSimulating;
            setIsSimulating(nextSim);
            pushToast(
              nextSim
                ? 'Simulasi order masuk diaktifkan (tiap 8 detik).'
                : 'Simulasi order masuk dihentikan.'
            );
          }}
        />

        {/* Mobile Search Bar */}
        <div className="md:hidden border-b border-[#DCE3E0] bg-white px-4 py-2">
          <div className="relative">
            <Search className="pointer-events-none absolute left-2.5 top-1/2 -translate-y-1/2 h-3.5 w-3.5 text-[#647571]" />
            <input
              type="text"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder="Cari ID order, customer, mitra..."
              className="w-full rounded border border-[#DCE3E0] bg-[#F6F8F7] pl-8 pr-3 py-1.5 text-xs focus:border-[#0F766E] focus:bg-white focus:outline-none"
            />
          </div>
        </div>

        <main className="flex-1 p-4 lg:p-6 max-w-[1440px] w-full mx-auto">
          {activeTab === 'dispatch' && (
            <LiveDispatchTab
              bookings={bookings}
              cleaners={cleaners}
              services={services}
              searchQuery={searchQuery}
              onUpdateStatus={handleUpdateBookingStatus}
              onAssignCleaner={handleAssignCleaner}
              onCreateBooking={handleCreateBooking}
              onResolveWarranty={handleResolveWarranty}
            />
          )}

          {activeTab === 'fleet' && (
            <FleetTab
              cleaners={cleaners}
              searchQuery={searchQuery}
              onToggleDuty={handleToggleCleanerDuty}
              onUpdateVerification={handleUpdateCleanerVerification}
              onRegisterCleaner={handleRegisterCleaner}
            />
          )}

          {activeTab === 'kos' && (
            <JuraganKosTab
              bulkOrders={bulkOrders}
              incidents={incidents}
              searchQuery={searchQuery}
              onUpdateBulkStatus={handleUpdateBulkStatus}
              onCreateBulkOrder={handleCreateBulkOrder}
              onUpdateIncident={handleUpdateIncident}
            />
          )}

          {activeTab === 'customers' && (
            <CustomersTab
              customers={customers}
              tickets={tickets}
              vouchers={vouchers}
              searchQuery={searchQuery}
              onToggleCustomerStatus={handleToggleCustomerStatus}
              onReplyTicket={handleReplyTicket}
              onGrantDiscount={handleCreateVoucher}
            />
          )}

          {activeTab === 'finance' && (
            <FinanceTab
              bookings={bookings}
              payouts={payouts}
              searchQuery={searchQuery}
              onDecidePayout={handleDecidePayout}
              onRefundBooking={handleRefundBooking}
            />
          )}

          {activeTab === 'pricing' && (
            <PricingTab
              services={services}
              vouchers={vouchers}
              rewards={rewards}
              aqiConfig={aqiConfig}
              searchQuery={searchQuery}
              onUpdateService={handleUpdateService}
              onCreateService={handleCreateService}
              onToggleVoucher={handleToggleVoucher}
              onCreateVoucher={handleCreateVoucher}
              onToggleReward={handleToggleReward}
              onUpdateAqiConfig={handleUpdateAqiConfig}
            />
          )}

          {activeTab === 'analytics' && (
            <AnalyticsTab
              bookings={bookings}
              cleaners={cleaners}
              bulkOrders={bulkOrders}
            />
          )}

          {activeTab === 'audit' && (
            <AuditTab
              logs={auditLogs}
              searchQuery={searchQuery}
              onSendBroadcast={handleSendBroadcast}
            />
          )}
        </main>
      </div>

      <ToastBar
        notices={notices}
        onDismiss={(id) => setNotices((prev) => prev.filter((item) => item.id !== id))}
      />
    </div>
  );
}

export default App;

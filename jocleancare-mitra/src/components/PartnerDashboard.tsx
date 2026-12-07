import React, { useEffect, useMemo, useRef, useState } from 'react';
import {
  AlertTriangle,
  CheckCircle2,
  ClipboardCheck,
  Clock,
  History,
  Hourglass,
  LogOut,
  MapPin,
  MessageCircle,
  MessageSquare,
  Navigation,
  Send,
  ShieldCheck,
  Star,
  Wallet,
  X,
} from 'lucide-react';
import {
  PartnerAccount,
  PartnerOrder,
  PartnerPayout,
  PartnerSnapshot,
  dispatchPartnerAction,
  formatRupiah,
  partnerNetShare,
  sanitizeWhatsapp,
  zoneLabel,
} from '../lib/partnerSync';

interface PartnerDashboardProps {
  partner: PartnerAccount;
  orders: PartnerOrder[];
  payouts: PartnerPayout[];
  isSyncConnected: boolean;
  onSignOut: () => void;
  onSnapshotUpdated: (snapshot: PartnerSnapshot) => void;
}

type PartnerTab = 'tasks' | 'history' | 'wallet';

export const PartnerDashboard: React.FC<PartnerDashboardProps> = ({
  partner,
  orders,
  payouts,
  isSyncConnected,
  onSignOut,
  onSnapshotUpdated,
}) => {
  const [activeTab, setActiveTab] = useState<PartnerTab>('tasks');
  const [onlyMyCluster, setOnlyMyCluster] = useState(true);
  const [busyOrderId, setBusyOrderId] = useState<string | null>(null);
  const [toast, setToast] = useState<{ text: string; tone: 'ok' | 'err' } | null>(null);

  const [incidentOrder, setIncidentOrder] = useState<PartnerOrder | null>(null);
  const [incidentRoom, setIncidentRoom] = useState('');
  const [incidentIssue, setIncidentIssue] = useState('');
  const [incidentPriority, setIncidentPriority] = useState<'Normal' | 'Sedang' | 'Tinggi'>('Sedang');

  const [chatOrderId, setChatOrderId] = useState<string | null>(null);
  const [chatDraft, setChatDraft] = useState('');
  const [sendingChat, setSendingChat] = useState(false);
  const chatScrollRef = useRef<HTMLDivElement | null>(null);

  const activeChatOrder = useMemo(
    () => (chatOrderId ? orders.find((o) => o.orderId === chatOrderId) || null : null),
    [orders, chatOrderId]
  );

  useEffect(() => {
    if (activeChatOrder && chatScrollRef.current) {
      chatScrollRef.current.scrollTop = chatScrollRef.current.scrollHeight;
    }
  }, [activeChatOrder?.chatMessages.length, activeChatOrder]);

  const sendOrderChat = async (text: string) => {
    const clean = text.trim();
    if (!activeChatOrder || !clean || sendingChat) return;
    setSendingChat(true);
    setChatDraft('');
    const res = await dispatchPartnerAction('SEND_ORDER_CHAT', {
      orderId: activeChatOrder.orderId,
      sender: 'cleaner',
      senderName: partner.name,
      text: clean,
    });
    setSendingChat(false);
    if (!res.ok) {
      notify(res.error || 'Gagal mengirim pesan chat.', 'err');
      setChatDraft(clean);
      return;
    }
    if (res.snapshot) onSnapshotUpdated(res.snapshot);
  };

  const notify = (text: string, tone: 'ok' | 'err' = 'ok') => {
    setToast({ text, tone });
    setTimeout(() => setToast(null), 3500);
  };

  const runAction = async (
    type: string,
    payload: Record<string, any>,
    successMsg: string
  ) => {
    const res = await dispatchPartnerAction(type, payload);
    if (!res.ok) {
      notify(res.error || 'Gagal memperbarui ke server.', 'err');
      return false;
    }
    if (res.snapshot) onSnapshotUpdated(res.snapshot);
    notify(successMsg, 'ok');
    return true;
  };

  const myActiveOrders = useMemo(
    () =>
      orders.filter(
        (o) =>
          !o.isCancelled &&
          o.status !== 'completed' &&
          o.cleanerId === partner.id
      ),
    [orders, partner.id]
  );

  const openQueue = useMemo(() => {
    if (partner.verificationStatus !== 'verified' || !partner.isOnDuty) {
      return [];
    }
    return orders.filter(
      (o) =>
        !o.isCancelled &&
        !o.isAssigned &&
        o.status === 'confirmed' &&
        (!onlyMyCluster || o.zone === partner.subCluster)
    );
  }, [orders, partner.verificationStatus, partner.isOnDuty, partner.subCluster, onlyMyCluster]);

  const completedOrders = useMemo(
    () =>
      orders.filter(
        (o) =>
          !o.isCancelled &&
          o.status === 'completed' &&
          o.cleanerId === partner.id
      ),
    [orders, partner.id]
  );

  const myPayouts = useMemo(
    () => payouts.filter((p) => p.cleanerId === partner.id),
    [payouts, partner.id]
  );

  const handleIncidentSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!incidentOrder || !incidentIssue.trim()) return;
    const ok = await runAction(
      'REPORT_INCIDENT',
      {
        propertyName: `${incidentOrder.customerName} (${incidentOrder.orderId})`,
        room: incidentRoom.trim() || incidentOrder.propertyLabel,
        issue: incidentIssue.trim(),
        reportedBy: partner.name,
        priority: incidentPriority,
      },
      `Kendala ${incidentOrder.orderId} diteruskan ke Admin.`
    );
    if (ok) {
      setIncidentOrder(null);
      setIncidentRoom('');
      setIncidentIssue('');
    }
  };

  const isVerified = partner.verificationStatus === 'verified';
  const isSuspended = partner.verificationStatus === 'suspended';

  return (
    <div className="min-h-screen bg-[#F4F6F5] text-[#0F1D1B]">
      {/* Operational Top Header */}
      <header className="sticky top-0 z-30 bg-[#0D3B36] text-white border-b border-white/10">
        <div className="max-w-6xl mx-auto px-4 lg:px-6 h-16 flex items-center justify-between gap-3">
          <div className="flex items-center gap-3 min-w-0">
            <div className="h-9 w-9 rounded-lg bg-[#0F766E] border border-white/20 flex items-center justify-center font-extrabold text-xs shrink-0">
              {partner.avatarInitials}
            </div>
            <div className="min-w-0">
              <div className="flex items-center gap-2">
                <span className="text-sm font-extrabold truncate">{partner.name}</span>
                <span className="hidden sm:inline-block rounded bg-white/10 px-2 py-0.5 text-[10.5px] font-semibold text-[#99F6E4]">
                  {zoneLabel(partner.subCluster)}
                </span>
              </div>
              <div className="text-[11px] text-[#CCFBF1]/80 flex items-center gap-2 truncate">
                <span className="font-mono">{partner.email}</span>
                <span>•</span>
                <span className="inline-flex items-center gap-1">
                  <span
                    className={`h-1.5 w-1.5 rounded-full ${
                      isSyncConnected ? 'bg-[#4ADE80]' : 'bg-[#FBBF24]'
                    }`}
                  />
                  {isSyncConnected ? 'Terhubung 3 Portal' : 'Sync Offline'}
                </span>
              </div>
            </div>
          </div>

          <div className="flex items-center gap-2.5">
            <button
              type="button"
              disabled={!isVerified}
              onClick={() =>
                void runAction(
                  'TOGGLE_DUTY',
                  { cleanerId: partner.id, actor: partner.name },
                  partner.isOnDuty ? 'Status diubah ke Offline.' : 'Status aktif Siaga Menerima Order.'
                )
              }
              className={`inline-flex items-center gap-2 rounded-lg px-3 py-1.5 text-xs font-bold border transition-colors ${
                !isVerified
                  ? 'border-white/15 bg-white/5 text-white/40 cursor-not-allowed'
                  : partner.isOnDuty
                  ? 'border-[#4ADE80]/50 bg-[#14532D] text-[#86EFAC]'
                  : 'border-white/20 bg-white/10 text-white/85'
              }`}
            >
              <span
                className={`h-2 w-2 rounded-full ${
                  partner.isOnDuty && isVerified ? 'bg-[#4ADE80]' : 'bg-[#94A3B8]'
                }`}
              />
              <span>{partner.isOnDuty ? 'SIAGA' : 'OFFLINE'}</span>
            </button>

            <button
              type="button"
              onClick={onSignOut}
              className="inline-flex items-center gap-1.5 rounded-lg border border-white/20 px-2.5 py-1.5 text-xs font-semibold text-[#FECACA] hover:bg-white/10"
            >
              <LogOut className="h-3.5 w-3.5" />
              <span className="hidden sm:inline">Keluar</span>
            </button>
          </div>
        </div>
      </header>

      <main className="max-w-6xl mx-auto px-4 lg:px-6 py-5 space-y-5">
        {toast && (
          <div
            className={`rounded-lg border px-4 py-2.5 text-xs font-semibold flex items-center gap-2 ${
              toast.tone === 'ok'
                ? 'border-[#A7F3D0] bg-[#ECFDF5] text-[#065F46]'
                : 'border-[#FECACA] bg-[#FEF2F2] text-[#991B1B]'
            }`}
          >
            <CheckCircle2 className="h-4 w-4 shrink-0" />
            <span>{toast.text}</span>
          </div>
        )}

        {/* KYC Pending / Suspended Gate */}
        {!isVerified && (
          <div
            className={`rounded-xl border p-4 ${
              isSuspended
                ? 'border-[#FCA5A5] bg-[#FEF2F2] text-[#7F1D1D]'
                : 'border-[#FCD34D] bg-[#FFFBEB] text-[#78350F]'
            }`}
          >
            <div className="flex items-start gap-3">
              <Hourglass className="h-5 w-5 shrink-0 mt-0.5" />
              <div className="space-y-2">
                <div className="text-sm font-extrabold">
                  {isSuspended
                    ? 'Akun Mitra Ditangguhkan Admin'
                    : 'Menunggu ACC Verifikasi KYC Admin'}
                </div>
                <p className="text-xs leading-relaxed">
                  {isSuspended
                    ? 'Akun sementara tidak dapat mengambil tugas. Hubungi Admin di Portal Admin untuk pemulihan.'
                    : 'Pendaftaran Anda sudah masuk ke antrean Portal Admin (:5173 & :8080). Setelah Admin menekan "Sahkan", layar ini akan membuka antrean order secara otomatis.'}
                </p>
                {!isSuspended && (
                  <div className="flex flex-wrap items-center gap-3 pt-1 text-[11px] font-semibold">
                    <span className="text-[#15803D]">1. Berkas Terkirim ✓</span>
                    <span className="text-[#B45309]">→ 2. Review Admin (:5173 / :8080)</span>
                    <span className="text-[#64748B]">→ 3. Siap Terima Order</span>
                  </div>
                )}
              </div>
            </div>
          </div>
        )}

        {/* Navigation Tab Bar */}
        <div className="flex items-center justify-between gap-3 flex-wrap">
          <div className="inline-flex rounded-lg border border-[#D9E2DF] bg-white p-1">
            <button
              type="button"
              onClick={() => setActiveTab('tasks')}
              className={`inline-flex items-center gap-1.5 rounded-md px-3.5 py-1.5 text-xs font-bold transition-colors ${
                activeTab === 'tasks'
                  ? 'bg-[#0D3B36] text-white'
                  : 'text-[#526360] hover:text-[#0F1D1B]'
              }`}
            >
              <ClipboardCheck className="h-3.5 w-3.5" />
              <span>Order &amp; Tugas ({myActiveOrders.length + openQueue.length})</span>
            </button>
            <button
              type="button"
              onClick={() => setActiveTab('history')}
              className={`inline-flex items-center gap-1.5 rounded-md px-3.5 py-1.5 text-xs font-bold transition-colors ${
                activeTab === 'history'
                  ? 'bg-[#0D3B36] text-white'
                  : 'text-[#526360] hover:text-[#0F1D1B]'
              }`}
            >
              <History className="h-3.5 w-3.5" />
              <span>Riwayat ({completedOrders.length})</span>
            </button>
            <button
              type="button"
              onClick={() => setActiveTab('wallet')}
              className={`inline-flex items-center gap-1.5 rounded-md px-3.5 py-1.5 text-xs font-bold transition-colors ${
                activeTab === 'wallet'
                  ? 'bg-[#0D3B36] text-white'
                  : 'text-[#526360] hover:text-[#0F1D1B]'
              }`}
            >
              <Wallet className="h-3.5 w-3.5" />
              <span>Dompet &amp; Payout</span>
            </button>
          </div>
        </div>

        {/* Asymmetric 12-Col Field Grid */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 items-start">
          {/* Primary Column (8 cols) */}
          <div className="lg:col-span-8 space-y-5">
            {activeTab === 'tasks' && (
              <>
                {/* Active Mission Cards */}
                <section className="space-y-3">
                  <div className="flex items-center justify-between">
                    <h2 className="text-sm font-extrabold text-[#0F1D1B]">
                      Tugas Aktif Saya ({myActiveOrders.length})
                    </h2>
                  </div>

                  {myActiveOrders.length === 0 ? (
                    <div className="rounded-xl border border-[#D9E2DF] bg-white p-6 text-center text-xs text-[#526360]">
                      Belum ada tugas aktif. Ambil order masuk di bawah atau tunggu penugasan Admin.
                    </div>
                  ) : (
                    myActiveOrders.map((order) => (
                      <ActiveMissionCard
                        key={order.orderId}
                        order={order}
                        busy={busyOrderId === order.orderId}
                        onAdvance={async (nextStatus, label) => {
                          setBusyOrderId(order.orderId);
                          await runAction(
                            'UPDATE_ORDER_STATUS',
                            {
                              orderId: order.orderId,
                              status: nextStatus,
                              cleanerId: partner.id,
                              actor: partner.name,
                            },
                            label
                          );
                          setBusyOrderId(null);
                        }}
                        onOpenIncident={() => setIncidentOrder(order)}
                        onOpenChat={() => setChatOrderId(order.orderId)}
                      />
                    ))
                  )}
                </section>

                {/* Open Incoming Orders Queue */}
                <section className="space-y-3">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div>
                      <h2 className="text-sm font-extrabold text-[#0F1D1B]">
                        Antrean Order Masuk ({openQueue.length})
                      </h2>
                      <p className="text-[11px] text-[#526360]">
                        Order terkonfirmasi dari Customer (:8080) &amp; Admin (:5173) siap diambil
                      </p>
                    </div>
                    <button
                      type="button"
                      onClick={() => setOnlyMyCluster((prev) => !prev)}
                      className={`rounded-md border px-2.5 py-1 text-xs font-semibold transition-colors ${
                        onlyMyCluster
                          ? 'border-[#0F766E] bg-[#F0FDFA] text-[#0F766E]'
                          : 'border-[#D9E2DF] bg-white text-[#526360]'
                      }`}
                    >
                      {onlyMyCluster
                        ? `Klaster: ${zoneLabel(partner.subCluster)}`
                        : 'Semua Klaster DIY'}
                    </button>
                  </div>

                  {!isVerified || !partner.isOnDuty ? (
                    <div className="rounded-xl border border-[#D9E2DF] bg-white p-5 text-xs text-[#526360]">
                      {!isVerified
                        ? 'Menunggu pengesahan KYC Admin untuk mengakses antrean order masuk.'
                        : 'Aktifkan status SIAGA di pojok kanan atas untuk menerima order masuk.'}
                    </div>
                  ) : openQueue.length === 0 ? (
                    <div className="rounded-xl border border-[#D9E2DF] bg-white p-6 text-center text-xs text-[#526360]">
                      Tidak ada order baru pada filter wilayah ini sekarang.
                    </div>
                  ) : (
                    <div className="space-y-3">
                      {openQueue.map((order) => (
                        <div
                          key={order.orderId}
                          className="rounded-xl border border-[#D9E2DF] bg-white p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-4"
                        >
                          <div className="space-y-1.5 min-w-0">
                            <div className="flex flex-wrap items-center gap-2">
                              <span className="font-mono text-xs font-bold text-[#0F766E]">
                                {order.orderId}
                              </span>
                              <span className="rounded bg-[#F0FDFA] border border-[#CCFBF1] px-2 py-0.5 text-[10.5px] font-bold text-[#0F766E]">
                                {zoneLabel(order.zone)}
                              </span>
                              <span className="text-[11px] text-[#526360]">{order.scheduleTime}</span>
                            </div>
                            <div className="text-sm font-bold text-[#0F1D1B]">
                              {order.serviceTitle} • {order.propertyLabel}
                            </div>
                            <div className="text-xs text-[#526360] flex items-start gap-1.5">
                              <MapPin className="h-3.5 w-3.5 shrink-0 mt-0.5 text-[#0F766E]" />
                              <span>{order.address}</span>
                            </div>
                            {order.notes && (
                              <div className="rounded border border-[#FDE68A] bg-[#FFFBEB] px-2.5 py-1.5 text-[11px] text-[#92400E]">
                                Catatan Customer: {order.notes}
                              </div>
                            )}
                          </div>

                          <div className="shrink-0 flex sm:flex-col items-center sm:items-end justify-between gap-2">
                            <div className="text-right">
                              <div className="text-[10.5px] text-[#526360]">Penghasilan bersih</div>
                              <div className="font-mono text-base font-extrabold text-[#0F766E]">
                                {formatRupiah(partnerNetShare(order.totalPrice))}
                              </div>
                            </div>
                            <button
                              type="button"
                              disabled={busyOrderId === order.orderId}
                              onClick={async () => {
                                setBusyOrderId(order.orderId);
                                await runAction(
                                  'CLAIM_ORDER',
                                  { orderId: order.orderId, cleanerId: partner.id },
                                  `Order ${order.orderId} berhasil diambil! Customer langsung ternotifikasi.`
                                );
                                setBusyOrderId(null);
                              }}
                              className="rounded-lg bg-[#0D3B36] hover:bg-[#0F766E] px-4 py-2 text-xs font-bold text-white disabled:opacity-60"
                            >
                              Ambil Order Ini
                            </button>
                          </div>
                        </div>
                      ))}
                    </div>
                  )}
                </section>
              </>
            )}

            {activeTab === 'history' && (
              <section className="space-y-3">
                <h2 className="text-sm font-extrabold text-[#0F1D1B]">
                  Riwayat Tugas Selesai ({completedOrders.length})
                </h2>
                {completedOrders.length === 0 ? (
                  <div className="rounded-xl border border-[#D9E2DF] bg-white p-8 text-center text-xs text-[#526360]">
                    Belum ada pekerjaan yang diselesaikan.
                  </div>
                ) : (
                  <div className="space-y-3">
                    {completedOrders.map((order) => (
                      <div
                        key={order.orderId}
                        className="rounded-xl border border-[#D9E2DF] bg-white p-4 space-y-2"
                      >
                        <div className="flex items-center justify-between gap-2">
                          <span className="font-mono text-xs font-bold text-[#0F766E]">
                            {order.orderId}
                          </span>
                          <span className="font-mono text-xs font-extrabold text-[#15803D]">
                            +{formatRupiah(partnerNetShare(order.totalPrice))}
                          </span>
                        </div>
                        <div className="text-sm font-bold text-[#0F1D1B]">
                          {order.serviceTitle} ({order.customerName})
                        </div>
                        <div className="text-xs text-[#526360]">{order.address}</div>
                        {order.userRating != null ? (
                          <div className="rounded-lg border border-[#FDE68A] bg-[#FFFBEB] p-2.5 text-xs">
                            <div className="flex items-center gap-1 font-bold text-[#B45309]">
                              <Star className="h-3.5 w-3.5 fill-current" />
                              <span>{order.userRating.toFixed(1)} / 5.0</span>
                            </div>
                            {order.userReview && (
                              <p className="mt-1 text-[#78350F]">"{order.userReview}"</p>
                            )}
                          </div>
                        ) : (
                          <div className="text-[11px] text-[#526360]">Menunggu ulasan pelanggan.</div>
                        )}
                      </div>
                    ))}
                  </div>
                )}
              </section>
            )}

            {activeTab === 'wallet' && (
              <section className="space-y-4">
                <div className="rounded-xl border border-[#D9E2DF] bg-white p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                  <div>
                    <div className="text-xs font-semibold text-[#526360]">
                      Saldo Dapat Dicairkan (Net 85% / Order)
                    </div>
                    <div className="mt-1 font-mono text-2xl font-extrabold text-[#0D3B36]">
                      {formatRupiah(partner.walletBalance)}
                    </div>
                    <div className="mt-1 text-xs text-[#526360]">
                      Rekening tujuan: <span className="font-semibold text-[#0F1D1B]">{partner.bankAccount}</span>
                    </div>
                  </div>
                  <button
                    type="button"
                    disabled={partner.walletBalance < 10000}
                    onClick={() =>
                      void runAction(
                        'REQUEST_PAYOUT',
                        { cleanerId: partner.id },
                        'Pengajuan pencairan saldo terkirim ke Admin Keuangan (:5173 / :8080).'
                      )
                    }
                    className="rounded-lg bg-[#0D3B36] hover:bg-[#0F766E] px-4 py-2.5 text-xs font-bold text-white disabled:opacity-40"
                  >
                    Ajukan Pencairan (Rp 0 Fee)
                  </button>
                </div>

                <div className="rounded-xl border border-[#D9E2DF] bg-white overflow-hidden">
                  <div className="border-b border-[#D9E2DF] px-4 py-3">
                    <h3 className="text-xs font-bold text-[#0F1D1B]">
                      Riwayat Pencairan Saldo ({myPayouts.length})
                    </h3>
                  </div>
                  {myPayouts.length === 0 ? (
                    <div className="p-6 text-center text-xs text-[#526360]">
                      Belum ada pengajuan pencairan saldo.
                    </div>
                  ) : (
                    <div className="divide-y divide-[#E7ECEA]">
                      {myPayouts.map((p) => (
                        <div key={p.id} className="px-4 py-3 flex items-center justify-between gap-3 text-xs">
                          <div>
                            <div className="font-mono font-bold text-[#0F1D1B]">{p.id}</div>
                            <div className="text-[11px] text-[#526360]">
                              {p.destination} • {p.requestedAt}
                            </div>
                          </div>
                          <div className="text-right">
                            <div className="font-mono font-bold text-[#0F1D1B]">
                              {formatRupiah(p.netAmount)}
                            </div>
                            <span
                              className={`inline-block mt-0.5 rounded px-2 py-0.5 text-[10px] font-bold ${
                                p.status === 'approved'
                                  ? 'bg-[#ECFDF3] text-[#15803D]'
                                  : p.status === 'rejected'
                                  ? 'bg-[#FEF2F2] text-[#B91C1C]'
                                  : 'bg-[#FFFBEB] text-[#B45309]'
                              }`}
                            >
                              {p.status === 'approved'
                                ? 'Disetujui Admin'
                                : p.status === 'rejected'
                                ? 'Ditolak'
                                : 'Menunggu Review Admin'}
                            </span>
                          </div>
                        </div>
                      ))}
                    </div>
                  )}
                </div>
              </section>
            )}
          </div>

          {/* Right Summary Ledger Rail (4 cols) */}
          <aside className="lg:col-span-4 space-y-4">
            <div className="rounded-xl border border-[#D9E2DF] bg-[#0D3B36] text-white p-5 space-y-3">
              <div className="flex items-center justify-between">
                <span className="text-xs text-[#CCFBF1]">Saldo Penghasilan</span>
                <Wallet className="h-4 w-4 text-[#5EEAD4]" />
              </div>
              <div className="font-mono text-2xl font-extrabold">
                {formatRupiah(partner.walletBalance)}
              </div>
              <div className="grid grid-cols-2 gap-2 pt-2 border-t border-white/15 text-xs">
                <div>
                  <div className="text-[10.5px] text-[#CCFBF1]/75">Rating Mitra</div>
                  <div className="font-mono font-bold mt-0.5">{partner.rating.toFixed(2)} ★</div>
                </div>
                <div>
                  <div className="text-[10.5px] text-[#CCFBF1]/75">Total Selesai</div>
                  <div className="font-mono font-bold mt-0.5">{partner.totalJobs} tugas</div>
                </div>
              </div>
              <button
                type="button"
                onClick={() => setActiveTab('wallet')}
                className="w-full rounded-lg bg-[#0F766E] hover:bg-[#14B8A6]/30 border border-white/15 py-2 text-xs font-bold text-white"
              >
                Kelola Pencairan Saldo
              </button>
            </div>

            <div className="rounded-xl border border-[#D9E2DF] bg-white p-4 space-y-2.5 text-xs">
              <div className="font-bold text-[#0F1D1B] flex items-center gap-1.5">
                <ShieldCheck className="h-4 w-4 text-[#0F766E]" />
                <span>Profil &amp; Kelengkapan KYC</span>
              </div>
              <div className="space-y-1.5 text-[11.5px] text-[#526360]">
                <div className="flex justify-between">
                  <span>Spesialisasi</span>
                  <span className="font-semibold text-[#0F1D1B]">{partner.role}</span>
                </div>
                <div className="flex justify-between">
                  <span>Klaster Operasi</span>
                  <span className="font-semibold text-[#0F1D1B]">{zoneLabel(partner.subCluster)}</span>
                </div>
                <div className="flex justify-between">
                  <span>SKCK Kepolisian</span>
                  <span className="font-bold text-[#0F766E]">
                    {partner.isVerifiedPoliceRecord ? 'Valid ✓' : 'Belum'}
                  </span>
                </div>
                <div className="flex justify-between">
                  <span>Surat Sehat</span>
                  <span className="font-bold text-[#0F766E]">
                    {partner.isHealthCheckPassed ? 'Lulus ✓' : 'Pending'}
                  </span>
                </div>
              </div>
            </div>
          </aside>
        </div>
      </main>

      {/* Incident Report Modal */}
      {incidentOrder && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-[#0F1D1B]/45 p-4"
          onClick={() => setIncidentOrder(null)}
        >
          <div
            className="w-full max-w-md rounded-xl border border-[#D9E2DF] bg-white p-5 space-y-4"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between border-b border-[#E2E8F0] pb-3">
              <div>
                <h3 className="text-sm font-extrabold text-[#0F1D1B]">
                  Lapor Kendala ke Admin
                </h3>
                <p className="text-[11px] text-[#526360]">
                  Order {incidentOrder.orderId} • {incidentOrder.customerName}
                </p>
              </div>
              <button
                type="button"
                onClick={() => setIncidentOrder(null)}
                className="text-xs text-[#526360]"
              >
                Tutup
              </button>
            </div>

            <form onSubmit={handleIncidentSubmit} className="space-y-3 text-xs">
              <div>
                <label className="block font-semibold text-[#0F1D1B] mb-1">
                  Area / Kamar Spesifik
                </label>
                <input
                  type="text"
                  value={incidentRoom}
                  onChange={(e) => setIncidentRoom(e.target.value)}
                  placeholder="Misal: Kamar Mandi Lantai 2 / AC Ruang Tamu"
                  className="w-full rounded-lg border border-[#D9E2DF] bg-[#F8FAFC] px-3 py-2 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>
              <div>
                <label className="block font-semibold text-[#0F1D1B] mb-1">
                  Prioritas Penanganan
                </label>
                <select
                  value={incidentPriority}
                  onChange={(e) =>
                    setIncidentPriority(e.target.value as 'Normal' | 'Sedang' | 'Tinggi')
                  }
                  className="w-full rounded-lg border border-[#D9E2DF] bg-[#F8FAFC] px-2.5 py-2"
                >
                  <option value="Normal">Normal</option>
                  <option value="Sedang">Sedang</option>
                  <option value="Tinggi">Tinggi (Urgent)</option>
                </select>
              </div>
              <div>
                <label className="block font-semibold text-[#0F1D1B] mb-1">
                  Deskripsi Kendala Lapangan
                </label>
                <textarea
                  rows={3}
                  required
                  value={incidentIssue}
                  onChange={(e) => setIncidentIssue(e.target.value)}
                  placeholder="Misal: Keran patah, butuh konfirmasi teknisi atau tambahan waktu..."
                  className="w-full rounded-lg border border-[#D9E2DF] bg-[#F8FAFC] px-3 py-2 focus:border-[#0F766E] focus:bg-white focus:outline-none"
                />
              </div>
              <div className="flex justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setIncidentOrder(null)}
                  className="rounded-lg border border-[#D9E2DF] px-3 py-1.5 text-[#526360]"
                >
                  Batal
                </button>
                <button
                  type="submit"
                  className="rounded-lg bg-[#0D3B36] hover:bg-[#0F766E] px-4 py-1.5 font-bold text-white"
                >
                  Kirim Laporan ke Admin
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Room Chat Grab/Gojek Order Drawer / Modal */}
      {activeChatOrder && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-end bg-[#0F1D1B]/45"
          onClick={() => setChatOrderId(null)}
        >
          <div
            className="h-full w-full max-w-md bg-[#F4F6F5] flex flex-col border-l border-[#D9E2DF]"
            onClick={(e) => e.stopPropagation()}
          >
            {/* Chat Header */}
            <div className="bg-[#0D3B36] text-white px-4 py-3.5 flex items-center justify-between gap-3">
              <div className="min-w-0">
                <div className="flex items-center gap-2">
                  <span className="text-sm font-extrabold truncate">
                    {activeChatOrder.customerName}
                  </span>
                  <span className="rounded bg-white/15 px-1.5 py-0.5 font-mono text-[10px] font-bold text-[#99F6E4]">
                    {activeChatOrder.orderId}
                  </span>
                </div>
                <div className="text-[11px] text-[#CCFBF1]/85 truncate mt-0.5">
                  {activeChatOrder.serviceTitle} • {activeChatOrder.address}
                </div>
              </div>
              <button
                type="button"
                onClick={() => setChatOrderId(null)}
                aria-label="Tutup room chat"
                className="rounded-lg p-1.5 hover:bg-white/10 text-white/85"
              >
                <X className="h-4 w-4" />
              </button>
            </div>

            {/* Live Messages Stream */}
            <div ref={chatScrollRef} className="flex-1 overflow-y-auto p-4 space-y-3">
              {activeChatOrder.chatMessages.length === 0 ? (
                <div className="h-full flex flex-col items-center justify-center text-center px-6 text-[#526360]">
                  <MessageSquare className="h-8 w-8 text-[#0F766E] mb-2 opacity-75" />
                  <p className="text-xs font-bold text-[#0F1D1B]">
                    Room Chat Pesanan Terbuka
                  </p>
                  <p className="text-[11.5px] mt-1 leading-relaxed">
                    Kirim kabar keberangkatan atau tanya patokan lokasi langsung ke aplikasi Customer (:8080).
                  </p>
                </div>
              ) : (
                activeChatOrder.chatMessages.map((msg, idx) => {
                  const isMe = msg.sender === 'cleaner';
                  const tag =
                    msg.senderName ||
                    (msg.sender === 'customer'
                      ? activeChatOrder.customerName
                      : msg.sender === 'admin'
                      ? 'Admin'
                      : partner.name);
                  return (
                    <div
                      key={`${idx}-${msg.time}`}
                      className={`flex ${isMe ? 'justify-end' : 'justify-start'}`}
                    >
                      <div
                        className={`max-w-[82%] rounded-xl px-3.5 py-2.5 text-xs ${
                          isMe
                            ? 'bg-[#0D3B36] text-white rounded-br-sm'
                            : 'bg-white text-[#0F1D1B] border border-[#D9E2DF] rounded-bl-sm'
                        }`}
                      >
                        {!isMe && (
                          <div className="text-[10px] font-bold text-[#0F766E] mb-1">
                            {tag}
                          </div>
                        )}
                        <p className="leading-relaxed whitespace-pre-wrap">{msg.text}</p>
                        <div
                          className={`mt-1 text-[9.5px] font-mono ${
                            isMe ? 'text-white/70 text-right' : 'text-[#64748B]'
                          }`}
                        >
                          {msg.time}
                        </div>
                      </div>
                    </div>
                  );
                })
              )}
            </div>

            {/* Grab/Gojek Partner Quick Replies */}
            <div className="px-3 py-2 border-t border-[#E2E8F0] bg-white/80 flex gap-1.5 overflow-x-auto">
              {[
                'Halo kak, saya sudah berangkat menuju lokasi',
                'Saya sudah tiba di depan lokasi ya kak',
                'Boleh info patokan atau nomor kamarnya kak?',
                'Pembersihan selesai, silakan dicek ya kak',
              ].map((tpl) => (
                <button
                  key={tpl}
                  type="button"
                  onClick={() => void sendOrderChat(tpl)}
                  className="shrink-0 rounded-full border border-[#D9E2DF] bg-white hover:border-[#0F766E] px-3 py-1 text-[11px] font-semibold text-[#334155]"
                >
                  {tpl}
                </button>
              ))}
            </div>

            {/* Chat Composer */}
            <form
              onSubmit={(e) => {
                e.preventDefault();
                void sendOrderChat(chatDraft);
              }}
              className="p-3 bg-white border-t border-[#D9E2DF] flex items-center gap-2"
            >
              <input
                type="text"
                value={chatDraft}
                onChange={(e) => setChatDraft(e.target.value)}
                placeholder="Ketik pesan ke pelanggan..."
                className="flex-1 rounded-full border border-[#D9E2DF] bg-[#F8FAFC] px-4 py-2 text-xs text-[#0F1D1B] focus:border-[#0F766E] focus:bg-white focus:outline-none"
              />
              <button
                type="submit"
                disabled={sendingChat || !chatDraft.trim()}
                className="h-9 w-9 rounded-full bg-[#0D3B36] hover:bg-[#0F766E] text-white inline-flex items-center justify-center disabled:opacity-50"
                aria-label="Kirim pesan"
              >
                <Send className="h-4 w-4" />
              </button>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};

interface ActiveMissionCardProps {
  order: PartnerOrder;
  busy: boolean;
  onAdvance: (nextStatus: 'onTheWay' | 'inProgress' | 'completed', label: string) => void;
  onOpenIncident: () => void;
  onOpenChat: () => void;
}

const STEPS: { key: 'confirmed' | 'onTheWay' | 'inProgress' | 'completed'; label: string }[] = [
  { key: 'confirmed', label: 'Diterima' },
  { key: 'onTheWay', label: 'Menuju Lokasi' },
  { key: 'inProgress', label: 'Dikerjakan' },
  { key: 'completed', label: 'Selesai' },
];

const ActiveMissionCard: React.FC<ActiveMissionCardProps> = ({
  order,
  busy,
  onAdvance,
  onOpenIncident,
  onOpenChat,
}) => {
  const stepIndex = STEPS.findIndex((s) => s.key === order.status);
  const waNum = sanitizeWhatsapp(order.customerPhone);
  const isWarranty = order.warrantyStatus === 'claimed' || order.warrantyStatus === 'reclean';

  const nextAction =
    order.status === 'confirmed'
      ? {
          status: 'onTheWay' as const,
          cta: 'Berangkat ke Lokasi Sekarang',
          toast: `Status ${order.orderId} diubah menjadi Menuju Lokasi.`,
        }
      : order.status === 'onTheWay'
      ? {
          status: 'inProgress' as const,
          cta: 'Tiba & Mulai Pembersihan',
          toast: `Pekerjaan ${order.orderId} dimulai.`,
        }
      : {
          status: 'completed' as const,
          cta: `Selesaikan Pekerjaan (+${formatRupiah(partnerNetShare(order.totalPrice))})`,
          toast: `Pekerjaan ${order.orderId} selesai! Saldo masuk ke dompet Mitra.`,
        };

  return (
    <div className="rounded-xl border border-[#0F766E]/40 bg-white p-5 space-y-4">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <div className="flex flex-wrap items-center gap-2">
            <span className="font-mono text-xs font-extrabold text-[#0F766E]">
              {order.orderId}
            </span>
            <span className="rounded bg-[#F0FDFA] border border-[#CCFBF1] px-2 py-0.5 text-[10.5px] font-bold text-[#0F766E]">
              {zoneLabel(order.zone)}
            </span>
            {isWarranty && (
              <span className="inline-flex items-center gap-1 rounded bg-[#FEF3C7] border border-[#FCD34D] px-2 py-0.5 text-[10.5px] font-bold text-[#92400E]">
                <AlertTriangle className="h-3 w-3" />
                KLAIM GARANSI / RE-CLEAN
              </span>
            )}
          </div>
          <h3 className="mt-1 text-base font-extrabold text-[#0F1D1B]">
            {order.serviceTitle} • {order.propertyLabel}
          </h3>
          <p className="text-xs text-[#526360]">
            Pelanggan: <span className="font-semibold text-[#0F1D1B]">{order.customerName}</span> • {order.scheduleTime}
          </p>
        </div>

        <div className="text-right">
          <div className="text-[11px] text-[#526360]">Hak Bersih (85%)</div>
          <div className="font-mono text-lg font-extrabold text-[#0D3B36]">
            {formatRupiah(partnerNetShare(order.totalPrice))}
          </div>
          <div className="text-[10.5px] text-[#526360]">{order.paymentMethod}</div>
        </div>
      </div>

      {/* Signature 4-Step Mission Track */}
      <div className="grid grid-cols-4 gap-2 pt-1">
        {STEPS.map((s, idx) => {
          const done = idx <= stepIndex;
          const active = idx === stepIndex;
          return (
            <div key={s.key} className="space-y-1.5">
              <div
                className={`h-1.5 rounded-full transition-colors ${
                  done ? 'bg-[#0F766E]' : 'bg-[#E2E8F0]'
                }`}
              />
              <div
                className={`text-[11px] truncate ${
                  active
                    ? 'font-extrabold text-[#0D3B36]'
                    : done
                    ? 'font-semibold text-[#0F766E]'
                    : 'text-[#64748B]'
                }`}
              >
                {idx + 1}. {s.label}
              </div>
            </div>
          );
        })}
      </div>

      <div className="rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] p-3 space-y-1.5 text-xs">
        <div className="flex items-start gap-2 text-[#0F1D1B]">
          <MapPin className="h-4 w-4 shrink-0 mt-0.5 text-[#0F766E]" />
          <span>{order.address}</span>
        </div>
        {order.notes && (
          <div className="text-[11.5px] text-[#92400E] bg-[#FFFBEB] border border-[#FDE68A] rounded px-2.5 py-1.5">
            Catatan: {order.notes}
          </div>
        )}
      </div>

      <div className="flex flex-wrap items-center gap-2.5 pt-1">
        <button
          type="button"
          disabled={busy}
          onClick={() => onAdvance(nextAction.status, nextAction.toast)}
          className="flex-1 min-w-[200px] inline-flex items-center justify-center gap-2 rounded-lg bg-[#0D3B36] hover:bg-[#0F766E] px-4 py-2.5 text-xs font-extrabold text-white disabled:opacity-60"
        >
          <Navigation className="h-3.5 w-3.5" />
          <span>{busy ? 'Memperbarui...' : nextAction.cta}</span>
        </button>

        <button
          type="button"
          onClick={onOpenChat}
          className="inline-flex items-center gap-1.5 rounded-lg border border-[#0F766E] bg-[#F0FDFA] hover:bg-[#CCFBF1]/60 px-3 py-2.5 text-xs font-bold text-[#0F766E]"
        >
          <MessageSquare className="h-3.5 w-3.5" />
          <span>
            Chat Customer{order.chatMessages.length > 0 ? ` (${order.chatMessages.length})` : ''}
          </span>
        </button>

        {waNum && (
          <a
            href={`https://wa.me/${waNum}`}
            target="_blank"
            rel="noreferrer"
            className="inline-flex items-center gap-1.5 rounded-lg border border-[#D9E2DF] bg-white hover:bg-[#F8FAFC] px-3 py-2.5 text-xs font-semibold text-[#0F1D1B]"
          >
            <MessageCircle className="h-3.5 w-3.5 text-[#15803D]" />
            <span>WhatsApp</span>
          </a>
        )}

        <button
          type="button"
          onClick={onOpenIncident}
          className="inline-flex items-center gap-1.5 rounded-lg border border-[#FCA5A5] bg-[#FEF2F2] hover:bg-[#FEE2E2] px-3 py-2.5 text-xs font-semibold text-[#B91C1C]"
        >
          <Clock className="h-3.5 w-3.5" />
          <span>Lapor Kendala</span>
        </button>
      </div>
    </div>
  );
};

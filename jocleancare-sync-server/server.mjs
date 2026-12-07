import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const PORT = Number(process.env.PORT || 4100);
const DATA_DIR = path.join(__dirname, 'data');
const DATA_FILE = path.join(DATA_DIR, 'store.json');

const ADMIN_EMAIL = 'alfarezeljopalino1@gmail.com';
const PLATFORM_FEE_RATE = 0.15;

const UNASSIGNED_PLACEHOLDER = {
  id: 'cleaner_default',
  name: 'Menunggu Penugasan',
  role: 'Menunggu konfirmasi Admin',
  rating: 0.0,
  totalJobs: 0,
  experienceYears: 0,
  isVerifiedPoliceRecord: false,
  isHealthCheckPassed: false,
  avatarInitials: 'JC',
};

function createEmptyState() {
  return {
    version: 1,
    updatedAt: new Date().toISOString(),
    cleaners: [],
    orders: [],
    services: [],
    vouchers: [],
    rewards: [],
    aqiConfig: {
      isEnabled: false,
      zoneLabel: '',
      aqiScore: 0,
      humidityPct: 0,
      recommendedService: '',
      headline: '',
    },
    payouts: [],
    bulkOrders: [],
    incidents: [],
    customers: [],
    tickets: [],
    auditLogs: [],
  };
}

function normalizeZoneKey(raw) {
  const lower = String(raw || '').toLowerCase();
  if (lower === 'kotajogja' || lower.includes('kota yogyakarta')) return 'kotaJogja';
  if (lower === 'bantul' || lower.includes('bantul')) return 'bantul';
  if (lower === 'kulonprogo' || lower.includes('kulon progo') || lower.includes('gunungkidul')) {
    return 'kulonProgo';
  }
  return 'sleman';
}

function nowWib() {
  const d = new Date();
  const hh = String(d.getHours()).padStart(2, '0');
  const mm = String(d.getMinutes()).padStart(2, '0');
  return `Hari ini, ${hh}:${mm}`;
}

function ensureDataDir() {
  if (!fs.existsSync(DATA_DIR)) {
    fs.mkdirSync(DATA_DIR, { recursive: true });
  }
}

function loadStateFromDisk() {
  ensureDataDir();
  if (!fs.existsSync(DATA_FILE)) {
    const empty = createEmptyState();
    fs.writeFileSync(DATA_FILE, JSON.stringify(empty, null, 2), 'utf8');
    return empty;
  }
  try {
    const parsed = JSON.parse(fs.readFileSync(DATA_FILE, 'utf8'));
    return {
      ...createEmptyState(),
      ...parsed,
      aqiConfig: {
        ...createEmptyState().aqiConfig,
        ...(parsed.aqiConfig || {}),
      },
    };
  } catch {
    return createEmptyState();
  }
}

let state = loadStateFromDisk();
const sseClients = new Set();

function persistAndBroadcast() {
  ensureDataDir();
  state.version = (Number(state.version) || 0) + 1;
  state.updatedAt = new Date().toISOString();
  fs.writeFileSync(DATA_FILE, JSON.stringify(state, null, 2), 'utf8');

  const payload = `event: state\ndata: ${JSON.stringify(state)}\n\n`;
  for (const res of sseClients) {
    try {
      res.write(payload);
    } catch {
      sseClients.delete(res);
    }
  }
}

function addAudit(action, targetId, details, level = 'info', adminName = 'Bro Jopal (Admin)') {
  state.auditLogs.unshift({
    id: `AUD-${Math.floor(1000 + Math.random() * 8999)}`,
    timestamp: nowWib(),
    adminName,
    action,
    targetId,
    details,
    level,
  });
}

function initialsOf(name) {
  return String(name || '')
    .trim()
    .split(/\s+/)
    .filter(Boolean)
    .map((w) => w[0])
    .slice(0, 2)
    .join('')
    .toUpperCase() || 'MK';
}

function applyAction(type, payload = {}) {
  switch (type) {
    case 'RESET_ALL': {
      state = createEmptyState();
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'REGISTER_PARTNER': {
      const email = String(payload.email || '').trim().toLowerCase();
      if (!email) throw new Error('Email wajib diisi.');
      if (email === ADMIN_EMAIL) throw new Error('Email Admin Utama tidak dapat mendaftar sebagai Mitra.');
      const dup = state.cleaners.find((c) => (c.email || '').toLowerCase() === email);
      if (dup) return { ok: true, partner: dup, state };

      const id = `partner-${Date.now().toString().slice(-5)}`;
      const zoneKey = normalizeZoneKey(payload.subCluster);
      const cleanKtp = String(payload.ktpNumber || '').replace(/\D/g, '');
      const maskedKtp = cleanKtp.length >= 4 ? `KTP ****${cleanKtp.slice(-4)}` : 'KTP menunggu';
      const cleaner = {
        profile: {
          id,
          name: String(payload.name || '').trim() || 'Mitra JoCleanCare',
          role: String(payload.specialization || 'Mitra General Clean').trim(),
          rating: 0.0,
          totalJobs: 0,
          experienceYears: Number(payload.experienceYears) || 1,
          isVerifiedPoliceRecord: Boolean(payload.hasSkckDoc),
          isHealthCheckPassed: Boolean(payload.hasHealthDoc),
          avatarInitials: initialsOf(payload.name),
        },
        email,
        phoneNumber: String(payload.phone || '').trim(),
        zoneDetail: String(payload.zoneDetail || '').trim() || zoneKey,
        subCluster: zoneKey,
        isOnDuty: false,
        verificationStatus: 'pending',
        completionRate: 100.0,
        walletBalance: 0,
        bankAccount: String(payload.bankAccount || '').trim() || 'Belum diisi',
      };
      state.cleaners.unshift(cleaner);
      addAudit(
        'PARTNER_SELF_REGISTERED',
        id,
        `Calon mitra ${cleaner.profile.name} (${email}) mendaftar (${maskedKtp}) dan menunggu ACC Admin.`,
        'warning',
        'Portal Mitra'
      );
      persistAndBroadcast();
      return { ok: true, partner: cleaner, state };
    }

    case 'REGISTER_CLEANER': {
      const email = String(payload.email || '').trim().toLowerCase();
      const id = payload.id || `cleaner-${Date.now().toString().slice(-5)}`;
      const zoneKey = normalizeZoneKey(payload.subCluster);
      const hasSkck = Boolean(payload.hasSkck ?? payload.isVerifiedPoliceRecord ?? true);
      const hasHealth = Boolean(payload.hasHealth ?? payload.isHealthCheckPassed ?? true);
      const status = payload.verificationStatus || (hasSkck && hasHealth ? 'verified' : 'pending');
      const created = {
        profile: {
          id,
          name: String(payload.name || 'Mitra Baru').trim(),
          role: String(payload.role || 'Mitra Kebersihan').trim(),
          rating: Number(payload.rating) || 0.0,
          totalJobs: Number(payload.totalJobs) || 0,
          experienceYears: Number(payload.experienceYears) || 1,
          isVerifiedPoliceRecord: hasSkck,
          isHealthCheckPassed: hasHealth,
          avatarInitials: initialsOf(payload.name),
        },
        email,
        phoneNumber: String(payload.phoneNumber || payload.phone || '').trim(),
        zoneDetail: String(payload.zoneDetail || payload.zone || zoneKey).trim(),
        subCluster: zoneKey,
        isOnDuty: status === 'verified',
        verificationStatus: status,
        completionRate: 100.0,
        walletBalance: 0,
        bankAccount: String(payload.bankAccount || 'Belum diisi').trim(),
      };
      state.cleaners.unshift(created);
      addAudit('CLEANER_REGISTERED', id, `Mitra ${created.profile.name} (${email || '-'}) didaftarkan oleh Admin.`);
      persistAndBroadcast();
      return { ok: true, partner: created, state };
    }

    case 'TOGGLE_DUTY': {
      const idx = state.cleaners.findIndex((c) => c.profile?.id === payload.cleanerId);
      if (idx < 0) return { ok: false, error: 'Mitra tidak ditemukan' };
      const c = state.cleaners[idx];
      if (c.verificationStatus !== 'verified' && !c.isOnDuty) {
        return { ok: false, error: 'Akun mitra belum disahkan oleh Admin.' };
      }
      c.isOnDuty = !c.isOnDuty;
      addAudit(
        'CLEANER_DUTY_TOGGLED',
        c.profile.id,
        `${c.profile.name} diubah ke ${c.isOnDuty ? 'Siaga' : 'Off-duty'}.`,
        'info',
        payload.actor || 'Portal Operasi'
      );
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'UPDATE_VERIFICATION': {
      const idx = state.cleaners.findIndex((c) => c.profile?.id === payload.cleanerId);
      if (idx < 0) return { ok: false, error: 'Mitra tidak ditemukan' };
      const c = state.cleaners[idx];
      const nextStatus = payload.status;
      c.verificationStatus = nextStatus;
      if (typeof payload.skck === 'boolean') c.profile.isVerifiedPoliceRecord = payload.skck;
      if (typeof payload.health === 'boolean') c.profile.isHealthCheckPassed = payload.health;
      if (nextStatus === 'suspended') c.isOnDuty = false;
      if (nextStatus === 'verified') c.isOnDuty = true;
      addAudit(
        nextStatus === 'suspended' ? 'CLEANER_SUSPENDED' : 'VERIFY_CLEANER_KYC',
        `${c.profile.id} (${c.profile.name})`,
        `Status KYC diubah ke ${nextStatus}.`,
        nextStatus === 'suspended' ? 'security' : 'info'
      );
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'CLAIM_ORDER': {
      const oIdx = state.orders.findIndex((o) => o.booking?.orderId === payload.orderId);
      const cIdx = state.cleaners.findIndex((c) => c.profile?.id === payload.cleanerId);
      if (oIdx < 0 || cIdx < 0) return { ok: false, error: 'Order atau mitra tidak ditemukan' };
      const order = state.orders[oIdx];
      const cleaner = state.cleaners[cIdx];
      if (cleaner.verificationStatus !== 'verified') {
        return { ok: false, error: 'Mitra belum terverifikasi Admin.' };
      }
      if (order.isAssigned && order.booking?.cleaner?.id !== cleaner.profile.id) {
        return { ok: false, error: 'Order sudah diambil mitra lain.' };
      }
      order.booking.cleaner = cleaner.profile;
      order.booking.status = 'onTheWay';
      order.isAssigned = true;
      addAudit(
        'CLEANER_CLAIMED_JOB',
        order.booking.orderId,
        `${cleaner.profile.name} mengambil order dan sedang menuju lokasi.`,
        'info',
        cleaner.profile.name
      );
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'ASSIGN_CLEANER': {
      const oIdx = state.orders.findIndex((o) => o.booking?.orderId === payload.orderId);
      const cIdx = state.cleaners.findIndex((c) => c.profile?.id === payload.cleanerId);
      if (oIdx < 0 || cIdx < 0) return { ok: false, error: 'Order atau mitra tidak ditemukan' };
      const order = state.orders[oIdx];
      const cleaner = state.cleaners[cIdx];
      order.booking.cleaner = cleaner.profile;
      order.isAssigned = true;
      if (order.booking.status === 'confirmed') {
        order.booking.status = 'onTheWay';
      }
      addAudit('ASSIGN_CLEANER', order.booking.orderId, `Menugaskan ${cleaner.profile.name}.`);
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'UPDATE_ORDER_STATUS': {
      const oIdx = state.orders.findIndex((o) => o.booking?.orderId === payload.orderId);
      if (oIdx < 0) return { ok: false, error: 'Order tidak ditemukan' };
      const order = state.orders[oIdx];
      const prevStatus = order.booking.status;
      const nextStatus = payload.status;
      if (nextStatus === 'cancelled') {
        order.isCancelled = true;
        addAudit('ORDER_CANCELLED', order.booking.orderId, 'Pesanan dibatalkan.', 'warning');
        persistAndBroadcast();
        return { ok: true, state };
      }
      order.booking.status = nextStatus;
      if (nextStatus === 'completed' && prevStatus !== 'completed') {
        order.inspectionPassed = true;
        order.photosCount = order.photosCount || 4;
        const cleanerId = payload.cleanerId || order.booking?.cleaner?.id;
        const cIdx = state.cleaners.findIndex((c) => c.profile?.id === cleanerId);
        if (cIdx >= 0) {
          const share = Math.round((Number(order.booking.totalPrice) || 0) * (1 - PLATFORM_FEE_RATE));
          state.cleaners[cIdx].walletBalance = (Number(state.cleaners[cIdx].walletBalance) || 0) + share;
          state.cleaners[cIdx].profile.totalJobs = (Number(state.cleaners[cIdx].profile.totalJobs) || 0) + 1;
        }
        addAudit(
          'CLEANER_JOB_COMPLETED',
          order.booking.orderId,
          `Pekerjaan selesai. Saldo mitra dikreditkan 85% nilai transaksi.`,
          'info',
          order.booking?.cleaner?.name || 'Mitra'
        );
      } else {
        addAudit(
          'BOOKING_STATUS_UPDATED',
          order.booking.orderId,
          `Status order diperbarui menjadi ${nextStatus}.`,
          'info',
          payload.actor || 'Operasional'
        );
      }
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'CREATE_BOOKING': {
      const orderId = payload.orderId || `JCC-${Date.now().toString().slice(-5)}`;
      const cIdx = payload.cleanerId
        ? state.cleaners.findIndex((c) => c.profile?.id === payload.cleanerId)
        : -1;
      const cleanerProfile = cIdx >= 0 ? state.cleaners[cIdx].profile : UNASSIGNED_PLACEHOLDER;
      const zoneKey = normalizeZoneKey(payload.zone);
      state.orders.unshift({
        booking: {
          orderId,
          serviceTitle: String(payload.serviceTitle || 'Layanan Kebersihan'),
          propertyLabel: String(payload.propertyLabel || 'Order Manual'),
          scheduleTime: String(payload.scheduleTime || 'Hari ini'),
          address: String(payload.address || 'DI Yogyakarta'),
          cleaner: cleanerProfile,
          status: cIdx >= 0 ? 'onTheWay' : 'confirmed',
          totalPrice: Number(payload.totalPrice) || 0,
          userId: payload.userId || null,
          createdAt: new Date().toISOString(),
          paymentMethod: String(payload.paymentMethod || 'QRIS Real-Time'),
        },
        customerName: String(payload.customerName || 'Pelanggan JoClean'),
        customerPhone: String(payload.customerPhone || '-'),
        zone: zoneKey,
        isAssigned: cIdx >= 0,
        isCancelled: false,
        paymentStatus: 'paid',
        xenditRef: `XND-MNL-${orderId.replace(/\D/g, '')}`,
        warrantyStatus: 'none',
        inspectionPassed: false,
        photosCount: 0,
        notes: payload.notes || null,
        discountCode: payload.discountCode || null,
        chatMessages: [],
      });
      addAudit('MANUAL_ORDER_CREATED', orderId, `Order baru ${payload.customerName} dibuat.`);
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'SEND_ORDER_CHAT': {
      const oIdx = state.orders.findIndex((o) => o.booking?.orderId === payload.orderId);
      if (oIdx < 0) return { ok: false, error: 'Order tidak ditemukan' };
      const cleanText = String(payload.text || '').trim();
      if (!cleanText) return { ok: false, error: 'Pesan tidak boleh kosong' };
      const d = new Date();
      const hhmm = `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`;
      const order = state.orders[oIdx];
      order.chatMessages = Array.isArray(order.chatMessages) ? order.chatMessages : [];
      order.chatMessages.push({
        sender: String(payload.sender || 'customer'),
        senderName: String(payload.senderName || 'Pengguna'),
        text: cleanText,
        time: hhmm,
      });
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'RESOLVE_WARRANTY': {
      const oIdx = state.orders.findIndex((o) => o.booking?.orderId === payload.orderId);
      if (oIdx < 0) return { ok: false, error: 'Order tidak ditemukan' };
      const order = state.orders[oIdx];
      const res = payload.resolution;
      order.warrantyStatus = res;
      if (res === 'reclean') {
        order.booking.status = 'confirmed';
        order.inspectionPassed = false;
      } else if (res === 'refunded') {
        order.paymentStatus = 'refunded';
      }
      addAudit(
        'WARRANTY_RESOLUTION',
        order.booking.orderId,
        res === 'reclean' ? 'Re-clean gratis 24 jam disetujui.' : 'Refund penuh klaim garansi diproses.',
        res === 'refunded' ? 'security' : 'warning'
      );
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'REQUEST_PAYOUT': {
      const cIdx = state.cleaners.findIndex((c) => c.profile?.id === payload.cleanerId);
      if (cIdx < 0) return { ok: false, error: 'Mitra tidak ditemukan' };
      const c = state.cleaners[cIdx];
      const balance = Number(c.walletBalance) || 0;
      if (balance < 10000) return { ok: false, error: 'Saldo minimal pencairan Rp 10.000.' };
      const id = `PAY-${Math.floor(100 + Math.random() * 899)}`;
      state.payouts.unshift({
        id,
        cleanerId: c.profile.id,
        cleanerName: c.profile.name,
        grossAmount: balance,
        platformFeePct: 0,
        netAmount: balance,
        destination: c.bankAccount || 'Rekening Terdaftar',
        requestedAt: nowWib(),
        status: 'pending',
      });
      addAudit('PAYOUT_REQUESTED', id, `${c.profile.name} mengajukan pencairan Rp ${balance}.`, 'info', c.profile.name);
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'DECIDE_PAYOUT': {
      const pIdx = state.payouts.findIndex((p) => p.id === payload.payoutId);
      if (pIdx < 0) return { ok: false, error: 'Payout tidak ditemukan' };
      const payout = state.payouts[pIdx];
      const decision = payload.decision;
      payout.status = decision;
      if (decision === 'approved') {
        const cIdx = state.cleaners.findIndex((c) => c.profile?.id === payout.cleanerId);
        if (cIdx >= 0) {
          state.cleaners[cIdx].walletBalance = Math.max(
            0,
            (Number(state.cleaners[cIdx].walletBalance) || 0) - (Number(payout.grossAmount) || 0)
          );
        }
      }
      addAudit(
        decision === 'approved' ? 'PAYOUT_APPROVED' : 'PAYOUT_REJECTED',
        payout.id,
        `${decision} untuk ${payout.cleanerName} (Rp ${payout.netAmount}).`,
        'security'
      );
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'REFUND_BOOKING': {
      const oIdx = state.orders.findIndex((o) => o.booking?.orderId === payload.orderId);
      if (oIdx < 0) return { ok: false, error: 'Order tidak ditemukan' };
      state.orders[oIdx].paymentStatus = 'refunded';
      state.orders[oIdx].warrantyStatus = 'refunded';
      addAudit('XENDIT_REFUND_EXECUTED', payload.orderId, 'Pengembalian dana transaksi diproses.', 'security');
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'REPORT_INCIDENT': {
      const id = `INC-${Math.floor(100 + Math.random() * 899)}`;
      state.incidents.unshift({
        id,
        propertyName: String(payload.propertyName || 'Lokasi Pekerjaan'),
        room: String(payload.room || '-'),
        issue: String(payload.issue || ''),
        reportedBy: String(payload.reportedBy || 'Mitra'),
        priority: String(payload.priority || 'Sedang'),
        status: 'waiting',
        reportedAt: nowWib(),
        assignedTechnician: null,
      });
      addAudit('KOS_INCIDENT_REPORTED', id, `${payload.propertyName}: ${payload.issue}`, 'warning', payload.reportedBy || 'Mitra');
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'UPDATE_INCIDENT': {
      const idx = state.incidents.findIndex((i) => i.id === payload.id);
      if (idx < 0) return { ok: false, error: 'Insiden tidak ditemukan' };
      state.incidents[idx].status = payload.status;
      if (payload.assignedTechnician) {
        state.incidents[idx].assignedTechnician = payload.assignedTechnician;
      }
      addAudit('KOS_INCIDENT_UPDATED', payload.id, `Status kendala diubah menjadi ${payload.status}.`);
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'UPDATE_BULK_ORDER': {
      const idx = state.bulkOrders.findIndex((b) => b.id === payload.id);
      if (idx < 0) return { ok: false, error: 'Kontrak B2B tidak ditemukan' };
      const b = state.bulkOrders[idx];
      b.status = payload.status;
      if (payload.assignedCleaners !== undefined) {
        b.assignedCleaners = Number(payload.assignedCleaners);
      } else if (!b.assignedCleaners) {
        b.assignedCleaners = Math.max(1, Math.ceil((Number(b.roomCount) || 1) / 4));
      }
      addAudit('B2B_BULK_STATUS_UPDATED', payload.id, `Booking massal diubah ke ${payload.status}.`);
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'CREATE_BULK_ORDER': {
      const roomCount = Number(payload.roomCount) || 5;
      const discountPct = roomCount >= 10 ? 25 : roomCount >= 5 ? 20 : 0;
      const netTotal = Math.round(roomCount * 45000 * (1 - discountPct / 100));
      const id = payload.id || `KOS-B2B-${Math.floor(110 + Math.random() * 880)}`;
      state.bulkOrders.unshift({
        id,
        propertyName: String(payload.propertyName || 'Properti Kos'),
        ownerName: String(payload.ownerName || 'Pemilik Kos'),
        ownerPhone: String(payload.ownerPhone || '-'),
        zone: normalizeZoneKey(payload.zone),
        roomCount,
        turnoverDate: String(payload.turnoverDate || 'Minggu ini'),
        discountPct,
        netTotal,
        assignedCleaners: 0,
        status: 'pending',
      });
      addAudit('B2B_BULK_CREATED', id, `Kontrak massal ${roomCount} kamar (${payload.propertyName}).`);
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'TOGGLE_CUSTOMER_STATUS': {
      const idx = state.customers.findIndex((c) => c.uid === payload.uid);
      if (idx < 0) return { ok: false, error: 'Customer tidak ditemukan' };
      const nextActive = !state.customers[idx].isActive;
      state.customers[idx].isActive = nextActive;
      addAudit(
        'CUSTOMER_STATUS_UPDATED',
        payload.uid,
        `Akun ${state.customers[idx].fullName} ${nextActive ? 'diaktifkan' : 'dibatasi'}.`,
        nextActive ? 'info' : 'security'
      );
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'REPLY_TICKET': {
      const idx = state.tickets.findIndex((t) => t.id === payload.ticketId);
      if (idx < 0) return { ok: false, error: 'Tiket tidak ditemukan' };
      const t = state.tickets[idx];
      const cleanReply = String(payload.reply || '').trim();
      const resolve = Boolean(payload.resolve);
      const d = new Date();
      const hhmm = `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`;
      t.messages = Array.isArray(t.messages) ? t.messages : [];
      if (cleanReply) {
        t.messages.push({ sender: 'admin', text: cleanReply, time: hhmm });
        t.adminReply = cleanReply;
      }
      t.status = resolve ? 'resolved' : 'replied';
      t.updatedAt = nowWib();
      addAudit(resolve ? 'SUPPORT_TICKET_RESOLVED' : 'SUPPORT_TICKET_REPLIED', t.id, `Respon admin: "${cleanReply}"`);
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'CREATE_VOUCHER': {
      const code = String(payload.code || '').trim().toUpperCase().replace(/\s+/g, '');
      if (!code) throw new Error('Kode kupon wajib diisi.');
      const targetEmail = String(payload.targetCustomerEmail || '').trim().toLowerCase();
      state.vouchers.unshift({
        id: payload.id || `vouch-${Date.now().toString().slice(-4)}`,
        code,
        title: String(payload.title || `Promo ${code}`),
        isPercentage: Boolean(payload.isPercentage ?? true),
        discountValue: Number(payload.discountValue) || 10,
        minOrder: Number(payload.minOrder) || 0,
        usageCount: 0,
        usageLimit: Number(payload.usageLimit) || 100,
        isActive: true,
        expiresAt: String(payload.expiresAt || '2026-12-31'),
        targetSegment: String(payload.targetSegment || (targetEmail ? 'Khusus Pelanggan' : 'Semua Pengguna')),
        ...(targetEmail ? { targetCustomerEmail: targetEmail } : {}),
      });
      addAudit(
        targetEmail ? 'CUSTOMER_DISCOUNT_GRANTED' : 'VOUCHER_CREATED',
        code,
        targetEmail ? `Diskon personal ${code} untuk ${targetEmail}.` : `Kupon ${code} diterbitkan.`
      );
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'TOGGLE_VOUCHER': {
      const idx = state.vouchers.findIndex((v) => v.id === payload.id);
      if (idx < 0) return { ok: false, error: 'Voucher tidak ditemukan' };
      state.vouchers[idx].isActive = !state.vouchers[idx].isActive;
      addAudit('VOUCHER_STATUS_TOGGLED', state.vouchers[idx].code, `Status kupon diubah.`);
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'CREATE_SERVICE': {
      const id = payload.id ? String(payload.id).trim() : `srv-${Date.now().toString().slice(-5)}`;
      const existingIdx = state.services.findIndex((s) => s.id === id);
      const nextService = {
        id,
        title: String(payload.title || '').trim(),
        category: String(payload.category || 'Umum').trim(),
        basePrice: Number(payload.basePrice) || 50000,
        priceUnit: String(payload.priceUnit || 'per paket').trim(),
        estimatedHours: Number(payload.estimatedHours) || 2.0,
        isActive: payload.isActive !== undefined ? Boolean(payload.isActive) : true,
      };
      if (existingIdx >= 0) {
        state.services[existingIdx] = nextService;
      } else {
        state.services.push(nextService);
      }
      addAudit('SERVICE_CREATED', id, `Layanan "${payload.title}" ditambahkan.`);
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'UPDATE_SERVICE': {
      const idx = state.services.findIndex((s) => s.id === payload.id);
      if (idx < 0) return { ok: false, error: 'Layanan tidak ditemukan' };
      if (payload.basePrice !== undefined) state.services[idx].basePrice = Number(payload.basePrice);
      if (payload.isActive !== undefined) state.services[idx].isActive = Boolean(payload.isActive);
      addAudit('SERVICE_PRICING_UPDATED', payload.id, `Tarif layanan diperbarui.`);
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'TOGGLE_REWARD': {
      const idx = state.rewards.findIndex((r) => r.id === payload.id);
      if (idx < 0) return { ok: false, error: 'Reward tidak ditemukan' };
      state.rewards[idx].isActive = !state.rewards[idx].isActive;
      addAudit('JOCOINS_REWARD_TOGGLED', payload.id, 'Status reward JoCoins diperbarui.');
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'UPDATE_AQI': {
      state.aqiConfig = { ...state.aqiConfig, ...payload };
      addAudit('AQI_BANNER_UPDATED', state.aqiConfig.zoneLabel || 'AQI', 'Banner AQI diperbarui.');
      persistAndBroadcast();
      return { ok: true, state };
    }

    case 'BROADCAST': {
      addAudit(
        'FCM_BROADCAST_SENT',
        String(payload.segment || 'Semua'),
        `Push notif "${payload.title}" dikirim.`
      );
      persistAndBroadcast();
      return { ok: true, state };
    }

    default:
      return { ok: false, error: `Unknown action type: ${type}` };
  }
}

function sendJson(res, status, data) {
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
  });
  res.end(JSON.stringify(data));
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (chunk) => {
      raw += chunk;
      if (raw.length > 5 * 1024 * 1024) reject(new Error('Payload too large'));
    });
    req.on('end', () => {
      if (!raw.trim()) return resolve({});
      try {
        resolve(JSON.parse(raw));
      } catch (e) {
        reject(e);
      }
    });
    req.on('error', reject);
  });
}

const server = http.createServer(async (req, res) => {
  if (req.method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type',
    });
    return res.end();
  }

  const url = new URL(req.url || '/', `http://localhost:${PORT}`);

  if (req.method === 'GET' && url.pathname === '/api/health') {
    return sendJson(res, 200, {
      ok: true,
      version: state.version,
      updatedAt: state.updatedAt,
      counts: {
        cleaners: state.cleaners.length,
        orders: state.orders.length,
        customers: state.customers.length,
        vouchers: state.vouchers.length,
      },
    });
  }

  if (req.method === 'GET' && url.pathname === '/api/state') {
    return sendJson(res, 200, state);
  }

  if (req.method === 'GET' && url.pathname === '/api/events') {
    res.writeHead(200, {
      'Content-Type': 'text/event-stream; charset=utf-8',
      'Cache-Control': 'no-cache',
      Connection: 'keep-alive',
      'Access-Control-Allow-Origin': '*',
    });
    res.write(`event: state\ndata: ${JSON.stringify(state)}\n\n`);
    sseClients.add(res);
    req.on('close', () => sseClients.delete(res));
    return;
  }

  if (req.method === 'PUT' && url.pathname === '/api/state') {
    try {
      const body = await readBody(req);
      const base = createEmptyState();
      state = {
        ...base,
        cleaners: Array.isArray(body.cleaners) ? body.cleaners : state.cleaners,
        orders: Array.isArray(body.orders) ? body.orders : state.orders,
        services: Array.isArray(body.services) ? body.services : state.services,
        vouchers: Array.isArray(body.vouchers) ? body.vouchers : state.vouchers,
        rewards: Array.isArray(body.rewards) ? body.rewards : state.rewards,
        aqiConfig: body.aqiConfig || state.aqiConfig,
        payouts: Array.isArray(body.payouts) ? body.payouts : state.payouts,
        bulkOrders: Array.isArray(body.bulkOrders) ? body.bulkOrders : state.bulkOrders,
        incidents: Array.isArray(body.incidents) ? body.incidents : state.incidents,
        customers: Array.isArray(body.customers) ? body.customers : state.customers,
        tickets: Array.isArray(body.tickets) ? body.tickets : state.tickets,
        auditLogs: Array.isArray(body.auditLogs) ? body.auditLogs : state.auditLogs,
        version: state.version,
      };
      persistAndBroadcast();
      return sendJson(res, 200, { ok: true, version: state.version, updatedAt: state.updatedAt });
    } catch (e) {
      return sendJson(res, 400, { ok: false, error: String(e.message || e) });
    }
  }

  if (req.method === 'POST' && url.pathname === '/api/action') {
    try {
      const body = await readBody(req);
      const result = applyAction(body.type, body.payload || {});
      return sendJson(res, result.ok === false ? 400 : 200, result);
    } catch (e) {
      return sendJson(res, 400, { ok: false, error: String(e.message || e) });
    }
  }

  return sendJson(res, 404, { ok: false, error: 'Not found' });
});

server.listen(PORT, () => {
  console.log(`[JoCleanCare Sync Server] Listening on http://localhost:${PORT}`);
});

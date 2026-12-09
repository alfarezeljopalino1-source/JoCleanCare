import fs from 'node:fs';
import { get as blobGet, put as blobPut } from '@vercel/blob';
import { createTrainedModels, DEFAULT_ML_SAMPLES } from './_ml.mjs';
import { hasSupabaseConfig, loadStateFromSupabase, saveStateToSupabase } from './_supabase.mjs';

const ADMIN_EMAIL = 'alfarezeljopalino1@gmail.com';
const PLATFORM_FEE_RATE = 0.15;
const TMP_FILE = '/tmp/jocleancare_store.json';
const BLOB_PATH = 'jocleancare/state-v2.json';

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

const DEFAULT_SERVICES = [
  {
    id: 'cat_kos',
    title: 'Pembersihan Kamar Kos',
    category: 'Mahasiswa / Kos',
    basePrice: 35000,
    priceUnit: 'per kamar',
    estimatedHours: 1.5,
    isActive: true,
  },
  {
    id: 'cat_rumah',
    title: 'Pembersihan Rumah Tingkat / Keluarga',
    category: 'Harian / Rutin',
    basePrice: 85000,
    priceUnit: 'per paket',
    estimatedHours: 3.5,
    isActive: true,
  },
  {
    id: 'cat_deep',
    title: 'Deep Cleaning Ekstra Higienis',
    category: 'Intensif',
    basePrice: 120000,
    priceUnit: 'per ruang',
    estimatedHours: 4.5,
    isActive: true,
  },
  {
    id: 'cat_pindahan',
    title: 'Pindahan Kos / Rumah (Move-in / Move-out)',
    category: 'Pindahan',
    basePrice: 120000,
    priceUnit: 'per unit',
    estimatedHours: 5.0,
    isActive: true,
  },
  {
    id: 'cat_ac',
    title: 'Cuci AC & Alat Elektronik Rumah',
    category: 'Perawatan Elektronik',
    basePrice: 65000,
    priceUnit: 'per unit',
    estimatedHours: 1.5,
    isActive: true,
  },
  {
    id: 'cat_setrika',
    title: 'Setrika Rapi Express',
    category: 'Perawatan Pakaian',
    basePrice: 30000,
    priceUnit: 'per keranjang',
    estimatedHours: 1.5,
    isActive: true,
  },
  {
    id: 'cat_kasur',
    title: 'Vakum Hydro Tungau Kasur & Sofa',
    category: 'Sanitasi Kasur & Sofa',
    basePrice: 60000,
    priceUnit: 'per item',
    estimatedHours: 1.5,
    isActive: true,
  },
];

export function createInitialState() {
  return {
    version: 2,
    updatedAt: new Date().toISOString(),
    cleaners: [],
    orders: [],
    services: DEFAULT_SERVICES.map((s) => ({ ...s })),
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

function mergeWithDefaults(parsed = {}) {
  const base = createInitialState();
  return {
    ...base,
    ...parsed,
    services:
      Array.isArray(parsed.services) && parsed.services.length > 0
        ? parsed.services
        : base.services,
    aqiConfig: { ...base.aqiConfig, ...(parsed.aqiConfig || {}) },
  };
}

export function hasBlobStorage() {
  return Boolean(process.env.BLOB_READ_WRITE_TOKEN);
}

export function getMlSamples() {
  return Array.isArray(globalThis.__JCC_ML_SAMPLES__) && globalThis.__JCC_ML_SAMPLES__.length > 0
    ? globalThis.__JCC_ML_SAMPLES__
    : DEFAULT_ML_SAMPLES;
}

export function getStorageMode() {
  return globalThis.__JCC_STORAGE_MODE__ || (hasBlobStorage() ? 'vercel-blob' : 'local-tmp');
}

export function getState() {
  if (!globalThis.__JCC_VERCEL_STATE__) {
    try {
      if (fs.existsSync(TMP_FILE)) {
        const parsed = JSON.parse(fs.readFileSync(TMP_FILE, 'utf8'));
        globalThis.__JCC_VERCEL_STATE__ = mergeWithDefaults(parsed);
        return globalThis.__JCC_VERCEL_STATE__;
      }
    } catch {
      // fallback to fresh state
    }
    globalThis.__JCC_VERCEL_STATE__ = createInitialState();
  }
  return globalThis.__JCC_VERCEL_STATE__;
}

function writeTmpBackup(state) {
  try {
    fs.writeFileSync(TMP_FILE, JSON.stringify(state), 'utf8');
  } catch {
    // ignore read-only /tmp errors
  }
}

export async function loadPersistentState() {
  if (hasSupabaseConfig()) {
    const sb = await loadStateFromSupabase(DEFAULT_SERVICES);
    if (sb.ready && sb.state) {
      globalThis.__JCC_STORAGE_MODE__ = 'supabase-postgres';
      globalThis.__JCC_ML_SAMPLES__ = sb.mlSamples || DEFAULT_ML_SAMPLES;
      const merged = mergeWithDefaults(sb.state);
      globalThis.__JCC_VERCEL_STATE__ = merged;
      writeTmpBackup(merged);
      return merged;
    }
    if (sb.error) {
      console.warn('[Supabase] Belum siap atau tabel belum dibuat, fallback sementara:', sb.error);
    }
  }

  if (!hasBlobStorage()) {
    globalThis.__JCC_STORAGE_MODE__ = 'local-tmp';
    return getState();
  }

  globalThis.__JCC_STORAGE_MODE__ = 'vercel-blob';
  try {
    const res = await blobGet(BLOB_PATH, { access: 'private', useCache: false });
    if (res && res.statusCode === 200 && res.stream) {
      const text = await new Response(res.stream).text();
      if (text.trim()) {
        const parsed = JSON.parse(text);
        const merged = mergeWithDefaults(parsed);
        globalThis.__JCC_VERCEL_STATE__ = merged;
        writeTmpBackup(merged);
        return merged;
      }
    }
  } catch (err) {
    if (err?.name !== 'BlobNotFoundError') {
      console.warn('[BlobStore] Gagal memuat state, fallback ke cache lokal:', err?.message || err);
      return getState();
    }
  }

  const initial = getState();
  await savePersistentState(initial, { bumpVersion: false });
  return initial;
}

export async function savePersistentState(
  nextState = getState(),
  { bumpVersion = true, resetTables = false } = {}
) {
  globalThis.__JCC_VERCEL_STATE__ = nextState;
  if (bumpVersion) {
    nextState.version = (Number(nextState.version) || 0) + 1;
    nextState.updatedAt = new Date().toISOString();
  }
  writeTmpBackup(nextState);

  if (hasSupabaseConfig()) {
    const ok = await saveStateToSupabase(nextState, {
      resetTables,
      mlSamples: getMlSamples(),
    });
    if (ok) {
      globalThis.__JCC_STORAGE_MODE__ = 'supabase-postgres';
    }
  }

  if (hasBlobStorage()) {
    await blobPut(BLOB_PATH, JSON.stringify(nextState), {
      access: 'private',
      allowOverwrite: true,
      addRandomSuffix: false,
      contentType: 'application/json',
    });
  }
  return nextState;
}

export function setState(nextState) {
  globalThis.__JCC_VERCEL_STATE__ = nextState;
  persistState();
  return nextState;
}

function persistState() {
  const state = getState();
  state.version = (Number(state.version) || 0) + 1;
  state.updatedAt = new Date().toISOString();
  writeTmpBackup(state);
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

function initialsOf(name) {
  return (
    String(name || '')
      .trim()
      .split(/\s+/)
      .filter(Boolean)
      .map((w) => w[0])
      .slice(0, 2)
      .join('')
      .toUpperCase() || 'MK'
  );
}

function addAudit(state, action, targetId, details, level = 'info', adminName = 'Bro Jopal (Admin)') {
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

export function applyAction(type, payload = {}) {
  const state = getState();
  switch (type) {
    case 'RESET_ALL': {
      const prevVersion = Number(state.version) || 0;
      const next = createInitialState();
      next.version = Math.max(2, prevVersion);
      setState(next);
      return { ok: true, state: next };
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
      addAudit(state, 'PARTNER_SELF_REGISTERED', id, `Calon mitra ${cleaner.profile.name} (${email}) mendaftar (${maskedKtp}).`, 'warning', 'Portal Mitra');
      persistState();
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
      addAudit(state, 'CLEANER_REGISTERED', id, `Mitra ${created.profile.name} didaftarkan oleh Admin.`);
      persistState();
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
      addAudit(state, 'CLEANER_DUTY_TOGGLED', c.profile.id, `${c.profile.name} diubah ke ${c.isOnDuty ? 'Siaga' : 'Off-duty'}.`);
      persistState();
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
      addAudit(state, nextStatus === 'suspended' ? 'CLEANER_SUSPENDED' : 'VERIFY_CLEANER_KYC', c.profile.id, `Status KYC diubah ke ${nextStatus}.`);
      persistState();
      return { ok: true, state };
    }
    case 'CLAIM_ORDER': {
      const oIdx = state.orders.findIndex((o) => o.booking?.orderId === payload.orderId);
      const cIdx = state.cleaners.findIndex((c) => c.profile?.id === payload.cleanerId);
      if (oIdx < 0 || cIdx < 0) return { ok: false, error: 'Order atau mitra tidak ditemukan' };
      const order = state.orders[oIdx];
      const cleaner = state.cleaners[cIdx];
      if (cleaner.verificationStatus !== 'verified') return { ok: false, error: 'Mitra belum terverifikasi Admin.' };
      if (order.isAssigned && order.booking?.cleaner?.id !== cleaner.profile.id) {
        return { ok: false, error: 'Order sudah diambil mitra lain.' };
      }
      order.booking.cleaner = cleaner.profile;
      order.booking.status = 'onTheWay';
      order.isAssigned = true;
      addAudit(state, 'CLEANER_CLAIMED_JOB', order.booking.orderId, `${cleaner.profile.name} mengambil order.`);
      persistState();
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
      if (order.booking.status === 'confirmed') order.booking.status = 'onTheWay';
      addAudit(state, 'ASSIGN_CLEANER', order.booking.orderId, `Menugaskan ${cleaner.profile.name}.`);
      persistState();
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
        addAudit(state, 'ORDER_CANCELLED', order.booking.orderId, 'Pesanan dibatalkan.', 'warning');
        persistState();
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
        addAudit(state, 'CLEANER_JOB_COMPLETED', order.booking.orderId, 'Pekerjaan selesai.');
      } else {
        addAudit(state, 'BOOKING_STATUS_UPDATED', order.booking.orderId, `Status order diperbarui ke ${nextStatus}.`);
      }
      persistState();
      return { ok: true, state };
    }
    case 'CREATE_BOOKING': {
      const orderId = payload.orderId || `JCC-${Date.now().toString().slice(-5)}`;
      const cIdx = payload.cleanerId ? state.cleaners.findIndex((c) => c.profile?.id === payload.cleanerId) : -1;
      const cleanerProfile = cIdx >= 0 ? state.cleaners[cIdx].profile : UNASSIGNED_PLACEHOLDER;
      const mlEngine = createTrainedModels(getMlSamples());
      const serviceTitle = String(payload.serviceTitle || 'Layanan Kebersihan');
      const totalPrice = Number(payload.totalPrice) || 0;
      const mlDur = mlEngine.predictDuration({
        areaM2: Number(payload.areaM2 || 20),
        propertyTypeIndex: serviceTitle.toLowerCase().includes('rumah') ? 2 : 0,
        stainLevelIndex: serviceTitle.toLowerCase().includes('deep') ? 2 : 1,
        furnishingIndex: 1,
        hasBathroom: true,
      });
      const mlRisk = mlEngine.predictCancelRisk({
        leadTimeHours: Number(payload.leadTimeHours || 12),
        priceIdr: totalPrice || 50000,
        stainLevelIndex: serviceTitle.toLowerCase().includes('deep') ? 2 : 1,
        isWeekend: Boolean(payload.isWeekend),
      });
      state.orders.unshift({
        booking: {
          orderId,
          serviceTitle,
          propertyLabel: String(payload.propertyLabel || 'Order Manual'),
          scheduleTime: String(payload.scheduleTime || 'Hari ini'),
          address: String(payload.address || 'DI Yogyakarta'),
          cleaner: cleanerProfile,
          status: cIdx >= 0 ? 'onTheWay' : 'confirmed',
          totalPrice,
          userId: payload.userId || null,
          createdAt: new Date().toISOString(),
          paymentMethod: String(payload.paymentMethod || 'QRIS Real-Time'),
        },
        customerName: String(payload.customerName || 'Pelanggan JoClean'),
        customerPhone: String(payload.customerPhone || '-'),
        customerEmail: payload.customerEmail ? String(payload.customerEmail).toLowerCase() : '',
        zone: normalizeZoneKey(payload.zone),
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
        mlPredictedDurationMin: mlDur.predictedMinutes,
        mlCancelRiskScore: mlRisk.probability,
        mlCancelRiskLabel: mlRisk.label,
      });
      addAudit(state, 'MANUAL_ORDER_CREATED', orderId, `Order baru ${payload.customerName || 'Pelanggan'} dibuat (Prediksi ML: ${mlDur.predictedMinutes}m, Risiko Batal: ${mlRisk.label}).`);
      persistState();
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
      persistState();
      return { ok: true, state };
    }
    case 'RESOLVE_WARRANTY': {
      const oIdx = state.orders.findIndex((o) => o.booking?.orderId === payload.orderId);
      if (oIdx < 0) return { ok: false, error: 'Order tidak ditemukan' };
      const order = state.orders[oIdx];
      order.warrantyStatus = payload.resolution;
      if (payload.resolution === 'reclean') {
        order.booking.status = 'confirmed';
        order.inspectionPassed = false;
      } else if (payload.resolution === 'refunded') {
        order.paymentStatus = 'refunded';
      }
      addAudit(state, 'WARRANTY_RESOLUTION', order.booking.orderId, `Garansi: ${payload.resolution}.`);
      persistState();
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
      addAudit(state, 'PAYOUT_REQUESTED', id, `${c.profile.name} mengajukan pencairan Rp ${balance}.`);
      persistState();
      return { ok: true, state };
    }
    case 'DECIDE_PAYOUT': {
      const pIdx = state.payouts.findIndex((p) => p.id === payload.payoutId);
      if (pIdx < 0) return { ok: false, error: 'Payout tidak ditemukan' };
      const payout = state.payouts[pIdx];
      payout.status = payload.decision;
      if (payload.decision === 'approved') {
        const cIdx = state.cleaners.findIndex((c) => c.profile?.id === payout.cleanerId);
        if (cIdx >= 0) {
          state.cleaners[cIdx].walletBalance = Math.max(0, (Number(state.cleaners[cIdx].walletBalance) || 0) - (Number(payout.grossAmount) || 0));
        }
      }
      addAudit(state, payload.decision === 'approved' ? 'PAYOUT_APPROVED' : 'PAYOUT_REJECTED', payout.id, `${payload.decision} payout ${payout.cleanerName}.`, 'security');
      persistState();
      return { ok: true, state };
    }
    case 'REFUND_BOOKING': {
      const oIdx = state.orders.findIndex((o) => o.booking?.orderId === payload.orderId);
      if (oIdx < 0) return { ok: false, error: 'Order tidak ditemukan' };
      state.orders[oIdx].paymentStatus = 'refunded';
      state.orders[oIdx].warrantyStatus = 'refunded';
      addAudit(state, 'XENDIT_REFUND_EXECUTED', payload.orderId, 'Refund transaksi diproses.', 'security');
      persistState();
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
      addAudit(state, 'KOS_INCIDENT_REPORTED', id, `${payload.propertyName}: ${payload.issue}`, 'warning');
      persistState();
      return { ok: true, state };
    }
    case 'UPDATE_INCIDENT': {
      const idx = state.incidents.findIndex((i) => i.id === payload.id);
      if (idx < 0) return { ok: false, error: 'Insiden tidak ditemukan' };
      state.incidents[idx].status = payload.status;
      if (payload.assignedTechnician) state.incidents[idx].assignedTechnician = payload.assignedTechnician;
      addAudit(state, 'KOS_INCIDENT_UPDATED', payload.id, `Status kendala: ${payload.status}.`);
      persistState();
      return { ok: true, state };
    }
    case 'UPDATE_BULK_ORDER': {
      const idx = state.bulkOrders.findIndex((b) => b.id === payload.id);
      if (idx < 0) return { ok: false, error: 'Kontrak B2B tidak ditemukan' };
      const b = state.bulkOrders[idx];
      b.status = payload.status;
      b.assignedCleaners = payload.assignedCleaners !== undefined ? Number(payload.assignedCleaners) : (b.assignedCleaners || Math.max(1, Math.ceil((Number(b.roomCount) || 1) / 4)));
      addAudit(state, 'B2B_BULK_STATUS_UPDATED', payload.id, `Booking massal: ${payload.status}.`);
      persistState();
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
      addAudit(state, 'B2B_BULK_CREATED', id, `Kontrak massal ${roomCount} kamar.`);
      persistState();
      return { ok: true, state };
    }
    case 'TOGGLE_CUSTOMER_STATUS': {
      const idx = state.customers.findIndex((c) => c.uid === payload.uid);
      if (idx < 0) return { ok: false, error: 'Customer tidak ditemukan' };
      state.customers[idx].isActive = !state.customers[idx].isActive;
      addAudit(state, 'CUSTOMER_STATUS_UPDATED', payload.uid, `Status customer diubah.`);
      persistState();
      return { ok: true, state };
    }
    case 'CREATE_TICKET': {
      const id = payload.id || `TKT-${Math.floor(100 + Math.random() * 899)}`;
      const mlEngine = createTrainedModels(getMlSamples());
      const subject = String(payload.subject || 'Pertanyaan Pelanggan');
      const initialText = String(payload.message || subject);
      const cls = mlEngine.classifyTicket(`${subject} ${initialText}`);
      const d = new Date();
      const hhmm = `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`;
      state.tickets.unshift({
        id,
        customerName: String(payload.customerName || 'Pelanggan JoClean'),
        customerEmail: String(payload.customerEmail || '').toLowerCase(),
        subject,
        status: 'open',
        mlCategory: cls.category,
        mlConfidence: cls.confidence,
        messages: [{ sender: 'customer', text: initialText, time: hhmm }],
        updatedAt: nowWib(),
      });
      addAudit(state, 'SUPPORT_TICKET_CREATED', id, `Tiket "${subject}" diklasifikasikan ML Naive Bayes ke: ${cls.category} (${Math.round(cls.confidence * 100)}%).`);
      persistState();
      return { ok: true, classification: cls, state };
    }
    case 'REPLY_TICKET': {
      const idx = state.tickets.findIndex((t) => t.id === payload.ticketId);
      if (idx < 0) return { ok: false, error: 'Tiket tidak ditemukan' };
      const t = state.tickets[idx];
      const cleanReply = String(payload.reply || '').trim();
      const d = new Date();
      const hhmm = `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`;
      t.messages = Array.isArray(t.messages) ? t.messages : [];
      if (cleanReply) {
        t.messages.push({ sender: 'admin', text: cleanReply, time: hhmm });
        t.adminReply = cleanReply;
      }
      t.status = payload.resolve ? 'resolved' : 'replied';
      t.updatedAt = nowWib();
      addAudit(state, 'SUPPORT_TICKET_REPLIED', t.id, `Respon admin.`);
      persistState();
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
      addAudit(state, 'VOUCHER_CREATED', code, `Kupon ${code} diterbitkan.`);
      persistState();
      return { ok: true, state };
    }
    case 'TOGGLE_VOUCHER': {
      const idx = state.vouchers.findIndex((v) => v.id === payload.id);
      if (idx < 0) return { ok: false, error: 'Voucher tidak ditemukan' };
      state.vouchers[idx].isActive = !state.vouchers[idx].isActive;
      persistState();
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
      if (existingIdx >= 0) state.services[existingIdx] = nextService;
      else state.services.push(nextService);
      addAudit(state, 'SERVICE_CREATED', id, `Layanan "${payload.title}" ditambahkan.`);
      persistState();
      return { ok: true, state };
    }
    case 'UPDATE_SERVICE': {
      const idx = state.services.findIndex((s) => s.id === payload.id);
      if (idx < 0) return { ok: false, error: 'Layanan tidak ditemukan' };
      if (payload.basePrice !== undefined) state.services[idx].basePrice = Number(payload.basePrice);
      if (payload.isActive !== undefined) state.services[idx].isActive = Boolean(payload.isActive);
      addAudit(state, 'SERVICE_PRICING_UPDATED', payload.id, 'Tarif layanan diperbarui.');
      persistState();
      return { ok: true, state };
    }
    case 'TOGGLE_REWARD': {
      const idx = state.rewards.findIndex((r) => r.id === payload.id);
      if (idx < 0) return { ok: false, error: 'Reward tidak ditemukan' };
      state.rewards[idx].isActive = !state.rewards[idx].isActive;
      persistState();
      return { ok: true, state };
    }
    case 'UPDATE_AQI': {
      state.aqiConfig = { ...state.aqiConfig, ...payload };
      persistState();
      return { ok: true, state };
    }
    case 'BROADCAST': {
      addAudit(state, 'FCM_BROADCAST_SENT', String(payload.segment || 'Semua'), `Push notif "${payload.title}" dikirim.`);
      persistState();
      return { ok: true, state };
    }
    default:
      return { ok: false, error: `Unknown action type: ${type}` };
  }
}

export function setCors(res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT, PATCH, DELETE, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
}

export async function parseBody(req) {
  if (req.body && typeof req.body === 'object') return req.body;
  if (typeof req.body === 'string') return req.body.trim() ? JSON.parse(req.body) : {};
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (c) => (raw += c));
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

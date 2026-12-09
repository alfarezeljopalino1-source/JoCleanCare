import { createClient } from '@supabase/supabase-js';
import { createTrainedModels, DEFAULT_ML_SAMPLES } from './_ml.mjs';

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

let _cachedClient = null;

export function hasSupabaseConfig() {
  return Boolean(
    String(process.env.SUPABASE_URL || '').trim() &&
      String(process.env.SUPABASE_SERVICE_ROLE_KEY || '').trim()
  );
}

export function getSupabaseAdmin() {
  if (!hasSupabaseConfig()) return null;
  if (!_cachedClient) {
    _cachedClient = createClient(
      String(process.env.SUPABASE_URL || '').trim(),
      String(process.env.SUPABASE_SERVICE_ROLE_KEY || '').trim(),
      { auth: { persistSession: false, autoRefreshToken: false } }
    );
  }
  return _cachedClient;
}

function cleanerToRow(c) {
  const p = c.profile || {};
  return {
    id: String(p.id || c.id || ''),
    email: c.email ? String(c.email).toLowerCase() : null,
    name: String(p.name || 'Mitra JoCleanCare'),
    role_title: String(p.role || 'Mitra Kebersihan'),
    phone_number: String(c.phoneNumber || ''),
    sub_cluster: String(c.subCluster || 'sleman'),
    zone_detail: String(c.zoneDetail || c.subCluster || 'Sleman'),
    is_on_duty: Boolean(c.isOnDuty),
    verification_status: String(c.verificationStatus || 'pending'),
    rating: Number(p.rating) || 0,
    total_jobs: Number(p.totalJobs) || 0,
    experience_years: Number(p.experienceYears) || 1,
    completion_rate: Number(c.completionRate) || 100,
    wallet_balance: Number(c.walletBalance) || 0,
    bank_account: String(c.bankAccount || 'Belum diisi'),
    is_verified_police_record: Boolean(p.isVerifiedPoliceRecord),
    is_health_check_passed: Boolean(p.isHealthCheckPassed),
    avatar_initials: String(p.avatarInitials || 'JC'),
  };
}

function rowToCleaner(row) {
  return {
    profile: {
      id: row.id,
      name: row.name,
      role: row.role_title,
      rating: Number(row.rating) || 0,
      totalJobs: Number(row.total_jobs) || 0,
      experienceYears: Number(row.experience_years) || 1,
      isVerifiedPoliceRecord: Boolean(row.is_verified_police_record),
      isHealthCheckPassed: Boolean(row.is_health_check_passed),
      avatarInitials: row.avatar_initials || 'JC',
    },
    email: row.email || '',
    phoneNumber: row.phone_number || '',
    zoneDetail: row.zone_detail || row.sub_cluster || 'Sleman',
    subCluster: row.sub_cluster || 'sleman',
    isOnDuty: Boolean(row.is_on_duty),
    verificationStatus: row.verification_status || 'pending',
    completionRate: Number(row.completion_rate) || 100,
    walletBalance: Number(row.wallet_balance) || 0,
    bankAccount: row.bank_account || 'Belum diisi',
  };
}

function orderToRow(o, mlEngine) {
  const b = o.booking || {};
  const cleaner = b.cleaner || UNASSIGNED_PLACEHOLDER;
  let mlPredDur = o.mlPredictedDurationMin;
  let mlRiskScore = o.mlCancelRiskScore;
  let mlRiskLabel = o.mlCancelRiskLabel;

  if ((mlPredDur == null || mlRiskScore == null) && mlEngine) {
    const dur = mlEngine.predictDuration({
      areaM2: Number(o.areaM2 || 20),
      propertyTypeIndex: String(b.serviceTitle || '').toLowerCase().includes('rumah') ? 2 : 0,
      stainLevelIndex: String(b.serviceTitle || '').toLowerCase().includes('deep') ? 2 : 1,
      furnishingIndex: 1,
      hasBathroom: true,
    });
    const risk = mlEngine.predictCancelRisk({
      leadTimeHours: 12,
      priceIdr: Number(b.totalPrice) || 50000,
      stainLevelIndex: 1,
      isWeekend: false,
    });
    mlPredDur = dur.predictedMinutes;
    mlRiskScore = risk.probability;
    mlRiskLabel = risk.label;
  }

  return {
    order_id: String(b.orderId || ''),
    user_id: b.userId ? String(b.userId) : null,
    customer_name: String(o.customerName || 'Pelanggan JoClean'),
    customer_email: o.customerEmail ? String(o.customerEmail).toLowerCase() : null,
    customer_phone: String(o.customerPhone || '-'),
    service_title: String(b.serviceTitle || 'Layanan Kebersihan'),
    property_label: String(b.propertyLabel || 'Order Reguler'),
    schedule_time: String(b.scheduleTime || 'Hari ini'),
    address: String(b.address || 'DI Yogyakarta'),
    zone: String(o.zone || 'sleman'),
    total_price: Number(b.totalPrice) || 0,
    cleaner_id: String(cleaner.id || 'cleaner_default'),
    cleaner_name: String(cleaner.name || 'Menunggu Penugasan'),
    cleaner_snapshot: cleaner,
    status: String(b.status || 'confirmed'),
    payment_status: String(o.paymentStatus || 'paid'),
    payment_method: String(b.paymentMethod || 'QRIS Real-Time'),
    xendit_ref: o.xenditRef ? String(o.xenditRef) : null,
    is_assigned: Boolean(o.isAssigned),
    is_cancelled: Boolean(o.isCancelled),
    warranty_status: String(o.warrantyStatus || 'none'),
    inspection_passed: Boolean(o.inspectionPassed),
    photos_count: Number(o.photosCount) || 0,
    notes: o.notes ?? null,
    discount_code: o.discountCode ?? null,
    chat_messages: Array.isArray(o.chatMessages) ? o.chatMessages : [],
    ml_predicted_duration_min: mlPredDur ?? null,
    ml_cancel_risk_score: mlRiskScore ?? null,
    ml_cancel_risk_label: mlRiskLabel ?? null,
  };
}

function rowToOrder(row) {
  const snapshot =
    row.cleaner_snapshot && typeof row.cleaner_snapshot === 'object' && row.cleaner_snapshot.id
      ? row.cleaner_snapshot
      : { ...UNASSIGNED_PLACEHOLDER, id: row.cleaner_id || 'cleaner_default', name: row.cleaner_name || 'Menunggu Penugasan' };

  return {
    booking: {
      orderId: row.order_id,
      serviceTitle: row.service_title,
      propertyLabel: row.property_label,
      scheduleTime: row.schedule_time,
      address: row.address,
      cleaner: snapshot,
      status: row.status,
      totalPrice: Number(row.total_price) || 0,
      userId: row.user_id ?? null,
      createdAt: row.created_at || new Date().toISOString(),
      paymentMethod: row.payment_method || 'QRIS Real-Time',
    },
    customerName: row.customer_name,
    customerEmail: row.customer_email || '',
    customerPhone: row.customer_phone || '-',
    zone: row.zone || 'sleman',
    isAssigned: Boolean(row.is_assigned),
    isCancelled: Boolean(row.is_cancelled),
    paymentStatus: row.payment_status || 'paid',
    xenditRef: row.xendit_ref || '',
    warrantyStatus: row.warranty_status || 'none',
    inspectionPassed: Boolean(row.inspection_passed),
    photosCount: Number(row.photos_count) || 0,
    notes: row.notes ?? null,
    discountCode: row.discount_code ?? null,
    chatMessages: Array.isArray(row.chat_messages) ? row.chat_messages : [],
    mlPredictedDurationMin: row.ml_predicted_duration_min ?? undefined,
    mlCancelRiskScore: row.ml_cancel_risk_score != null ? Number(row.ml_cancel_risk_score) : undefined,
    mlCancelRiskLabel: row.ml_cancel_risk_label ?? undefined,
  };
}

export async function loadStateFromSupabase(defaultServices) {
  const client = getSupabaseAdmin();
  if (!client) return { ready: false, state: null, mlSamples: DEFAULT_ML_SAMPLES };

  try {
    const [
      metaRes,
      servicesRes,
      cleanersRes,
      ordersRes,
      customersRes,
      vouchersRes,
      rewardsRes,
      payoutsRes,
      bulkRes,
      incidentsRes,
      ticketsRes,
      auditRes,
      mlRes,
    ] = await Promise.all([
      client.from('app_state_meta').select('*').eq('id', 1).maybeSingle(),
      client.from('services').select('*').order('id'),
      client.from('cleaners').select('*').order('created_at', { ascending: false }),
      client.from('orders').select('*').order('created_at', { ascending: false }),
      client.from('customers').select('*').order('created_at', { ascending: false }),
      client.from('vouchers').select('*').order('created_at', { ascending: false }),
      client.from('rewards').select('*'),
      client.from('payouts').select('*').order('created_at', { ascending: false }),
      client.from('bulk_orders').select('*').order('created_at', { ascending: false }),
      client.from('incidents').select('*').order('created_at', { ascending: false }),
      client.from('tickets').select('*').order('created_at', { ascending: false }),
      client.from('audit_logs').select('*').order('created_at', { ascending: false }).limit(100),
      client.from('ml_training_orders').select('*').order('id'),
    ]);

    if (servicesRes.error) {
      return { ready: false, error: servicesRes.error.message, state: null, mlSamples: DEFAULT_ML_SAMPLES };
    }

    const services = (servicesRes.data && servicesRes.data.length > 0)
      ? servicesRes.data.map((s) => ({
          id: s.id,
          title: s.title,
          category: s.category,
          basePrice: Number(s.base_price) || 0,
          priceUnit: s.price_unit,
          estimatedHours: Number(s.estimated_hours) || 1.5,
          isActive: Boolean(s.is_active),
        }))
      : defaultServices;

    const mlSamples = (mlRes.data && mlRes.data.length > 0) ? mlRes.data : DEFAULT_ML_SAMPLES;

    return {
      ready: true,
      mlSamples,
      state: {
        version: Number(metaRes.data?.version) || 2,
        updatedAt: metaRes.data?.updated_at || new Date().toISOString(),
        cleaners: (cleanersRes.data || []).map(rowToCleaner),
        orders: (ordersRes.data || []).map(rowToOrder),
        services,
        vouchers: (vouchersRes.data || []).map((v) => ({
          id: v.id,
          code: v.code,
          title: v.title,
          isPercentage: Boolean(v.is_percentage),
          discountValue: Number(v.discount_value) || 0,
          minOrder: Number(v.min_order) || 0,
          usageCount: Number(v.usage_count) || 0,
          usageLimit: Number(v.usage_limit) || 100,
          isActive: Boolean(v.is_active),
          expiresAt: v.expires_at || '2026-12-31',
          targetSegment: v.target_segment || 'Semua Pengguna',
          ...(v.target_customer_email ? { targetCustomerEmail: v.target_customer_email } : {}),
        })),
        rewards: (rewardsRes.data || []).map((r) => ({
          id: r.id,
          title: r.title,
          pointsRequired: Number(r.points_required) || 100,
          isActive: Boolean(r.is_active),
          ...(r.raw_data && typeof r.raw_data === 'object' ? r.raw_data : {}),
        })),
        aqiConfig: metaRes.data?.aqi_config || {
          isEnabled: false,
          zoneLabel: '',
          aqiScore: 0,
          humidityPct: 0,
          recommendedService: '',
          headline: '',
        },
        payouts: (payoutsRes.data || []).map((p) => ({
          id: p.id,
          cleanerId: p.cleaner_id,
          cleanerName: p.cleaner_name,
          grossAmount: Number(p.gross_amount) || 0,
          platformFeePct: Number(p.platform_fee_pct) || 0,
          netAmount: Number(p.net_amount) || 0,
          destination: p.destination,
          requestedAt: p.requested_at,
          status: p.status,
        })),
        bulkOrders: (bulkRes.data || []).map((b) => ({
          id: b.id,
          propertyName: b.property_name,
          ownerName: b.owner_name,
          ownerPhone: b.owner_phone,
          zone: b.zone,
          roomCount: Number(b.room_count) || 5,
          turnoverDate: b.turnover_date,
          discountPct: Number(b.discount_pct) || 20,
          netTotal: Number(b.net_total) || 0,
          assignedCleaners: Number(b.assigned_cleaners) || 0,
          status: b.status,
        })),
        incidents: (incidentsRes.data || []).map((i) => ({
          id: i.id,
          propertyName: i.property_name,
          room: i.room,
          issue: i.issue,
          reportedBy: i.reported_by,
          priority: i.priority,
          status: i.status,
          reportedAt: i.reported_at,
          assignedTechnician: i.assigned_technician,
        })),
        customers: (customersRes.data || []).map((c) => ({
          uid: c.uid,
          fullName: c.full_name,
          email: c.email,
          phoneNumber: c.phone_number,
          cityArea: c.city_area,
          totalOrders: Number(c.total_orders) || 0,
          totalSpent: Number(c.total_spent) || 0,
          joinedAt: c.joined_at,
          isActive: Boolean(c.is_active),
        })),
        tickets: (ticketsRes.data || []).map((t) => ({
          id: t.id,
          customerName: t.customer_name,
          customerEmail: t.customer_email || '',
          subject: t.subject,
          status: t.status,
          adminReply: t.admin_reply,
          mlCategory: t.ml_category ?? undefined,
          mlConfidence: t.ml_confidence != null ? Number(t.ml_confidence) : undefined,
          messages: Array.isArray(t.messages) ? t.messages : [],
          updatedAt: t.updated_at,
        })),
        auditLogs: (auditRes.data || []).map((a) => ({
          id: a.id,
          timestamp: a.timestamp_label,
          adminName: a.admin_name,
          action: a.action,
          targetId: a.target_id,
          details: a.details,
          level: a.level,
        })),
      },
    };
  } catch (err) {
    return { ready: false, error: String(err?.message || err), state: null, mlSamples: DEFAULT_ML_SAMPLES };
  }
}

export async function saveStateToSupabase(state, { resetTables = false, mlSamples = DEFAULT_ML_SAMPLES } = {}) {
  const client = getSupabaseAdmin();
  if (!client) return false;

  const mlEngine = createTrainedModels(mlSamples);

  if (resetTables) {
    await Promise.all([
      client.from('cleaners').delete().neq('id', ''),
      client.from('orders').delete().neq('order_id', ''),
      client.from('customers').delete().neq('uid', ''),
      client.from('vouchers').delete().neq('id', ''),
      client.from('payouts').delete().neq('id', ''),
      client.from('bulk_orders').delete().neq('id', ''),
      client.from('incidents').delete().neq('id', ''),
      client.from('tickets').delete().neq('id', ''),
      client.from('audit_logs').delete().neq('id', ''),
    ]);
  }

  const metaRes = await client.from('app_state_meta').upsert({
    id: 1,
    version: Number(state.version) || 2,
    aqi_config: state.aqiConfig || {},
    updated_at: state.updatedAt || new Date().toISOString(),
  });
  if (metaRes.error) return false;

  const ops = [];
  if (state.services?.length) {
    ops.push(
      client.from('services').upsert(
        state.services.map((s) => ({
          id: String(s.id),
          title: String(s.title),
          category: String(s.category),
          base_price: Number(s.basePrice) || 0,
          price_unit: String(s.priceUnit || 'per paket'),
          estimated_hours: Number(s.estimatedHours) || 1.5,
          is_active: Boolean(s.isActive),
        }))
      )
    );
  }
  if (state.cleaners?.length) {
    ops.push(client.from('cleaners').upsert(state.cleaners.map(cleanerToRow)));
  }
  if (state.orders?.length) {
    ops.push(client.from('orders').upsert(state.orders.map((o) => orderToRow(o, mlEngine))));
  }
  if (state.customers?.length) {
    ops.push(
      client.from('customers').upsert(
        state.customers.map((c) => ({
          uid: String(c.uid),
          full_name: String(c.fullName || 'Pelanggan JoClean'),
          email: String(c.email || ''),
          phone_number: String(c.phoneNumber || ''),
          city_area: String(c.cityArea || 'DI Yogyakarta'),
          total_orders: Number(c.totalOrders) || 0,
          total_spent: Number(c.totalSpent) || 0,
          joined_at: c.joinedAt ? String(c.joinedAt) : null,
          is_active: Boolean(c.isActive ?? true),
        }))
      )
    );
  }
  if (state.vouchers?.length) {
    ops.push(
      client.from('vouchers').upsert(
        state.vouchers.map((v) => ({
          id: String(v.id),
          code: String(v.code),
          title: String(v.title),
          is_percentage: Boolean(v.isPercentage),
          discount_value: Number(v.discountValue) || 0,
          min_order: Number(v.minOrder) || 0,
          usage_count: Number(v.usageCount) || 0,
          usage_limit: Number(v.usageLimit) || 100,
          is_active: Boolean(v.isActive),
          expires_at: String(v.expiresAt || '2026-12-31'),
          target_segment: String(v.targetSegment || 'Semua Pengguna'),
          target_customer_email: v.targetCustomerEmail || null,
        }))
      )
    );
  }
  if (state.payouts?.length) {
    ops.push(
      client.from('payouts').upsert(
        state.payouts.map((p) => ({
          id: String(p.id),
          cleaner_id: String(p.cleanerId),
          cleaner_name: String(p.cleanerName),
          gross_amount: Number(p.grossAmount) || 0,
          platform_fee_pct: Number(p.platformFeePct) || 0,
          net_amount: Number(p.netAmount) || 0,
          destination: String(p.destination || 'Rekening Terdaftar'),
          requested_at: String(p.requestedAt || ''),
          status: String(p.status || 'pending'),
        }))
      )
    );
  }
  if (state.bulkOrders?.length) {
    ops.push(
      client.from('bulk_orders').upsert(
        state.bulkOrders.map((b) => ({
          id: String(b.id),
          property_name: String(b.propertyName),
          owner_name: String(b.ownerName),
          owner_phone: String(b.ownerPhone || '-'),
          zone: String(b.zone || 'sleman'),
          room_count: Number(b.roomCount) || 5,
          turnover_date: b.turnoverDate || null,
          discount_pct: Number(b.discountPct) || 20,
          net_total: Number(b.netTotal) || 0,
          assigned_cleaners: Number(b.assignedCleaners) || 0,
          status: String(b.status || 'pending'),
        }))
      )
    );
  }
  if (state.incidents?.length) {
    ops.push(
      client.from('incidents').upsert(
        state.incidents.map((i) => ({
          id: String(i.id),
          property_name: String(i.propertyName),
          room: String(i.room || '-'),
          issue: String(i.issue || ''),
          reported_by: String(i.reportedBy || 'Mitra'),
          priority: String(i.priority || 'Sedang'),
          status: String(i.status || 'waiting'),
          reported_at: i.reportedAt || null,
          assigned_technician: i.assignedTechnician || null,
        }))
      )
    );
  }
  if (state.tickets?.length) {
    ops.push(
      client.from('tickets').upsert(
        state.tickets.map((t) => {
          const textForMl = `${t.subject || ''} ${t.messages?.[0]?.text || ''}`;
          const cls = t.mlCategory
            ? { category: t.mlCategory, confidence: t.mlConfidence ?? 0.9 }
            : mlEngine.classifyTicket(textForMl);
          return {
            id: String(t.id),
            customer_name: String(t.customerName || 'Pelanggan'),
            customer_email: t.customerEmail ? String(t.customerEmail).toLowerCase() : null,
            subject: String(t.subject || ''),
            status: String(t.status || 'open'),
            admin_reply: t.adminReply || null,
            ml_category: cls.category,
            ml_confidence: cls.confidence,
            messages: Array.isArray(t.messages) ? t.messages : [],
            updated_at: t.updatedAt || null,
          };
        })
      )
    );
  }
  if (state.auditLogs?.length) {
    ops.push(
      client.from('audit_logs').upsert(
        state.auditLogs.slice(0, 100).map((a) => ({
          id: String(a.id),
          timestamp_label: String(a.timestamp || ''),
          admin_name: String(a.adminName || 'Admin'),
          action: String(a.action || ''),
          target_id: a.targetId ? String(a.targetId) : null,
          details: a.details ? String(a.details) : null,
          level: String(a.level || 'info'),
        }))
      )
    );
  }

  const results = await Promise.all(ops);
  const failed = results.find((r) => r.error);
  if (failed?.error) {
    console.warn('[Supabase] Partial upsert error:', failed.error.message);
  }
  return true;
}

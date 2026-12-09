import {
  applyAction,
  createInitialState,
  getMlSamples,
  getState,
  getStorageMode,
  hasBlobStorage,
  loadPersistentState,
  parseBody,
  savePersistentState,
  setCors,
} from './_store.mjs';
import { getAiProviderStatus, runAiAnalysis } from './_ai.mjs';
import { createTrainedModels } from './_ml.mjs';
import { hasSupabaseConfig } from './_supabase.mjs';

function resolveRoute(req) {
  const rawUrl = String(req.url || '/');
  const parsed = new URL(rawUrl, 'http://localhost');
  const routeParam = parsed.searchParams.get('route');
  if (routeParam) return routeParam.toLowerCase();
  const segments = parsed.pathname.split('/').filter(Boolean);
  return (segments[segments.length - 1] || '').toLowerCase();
}

export default async function handler(req, res) {
  setCors(res);
  res.setHeader('Cache-Control', 'no-store, max-age=0');

  if (req.method === 'OPTIONS') {
    return res.status(204).end();
  }

  const route = resolveRoute(req);

  if (route === 'health') {
    if (req.method !== 'GET') {
      return res.status(405).json({ ok: false, error: 'Method not allowed' });
    }
    const state = await loadPersistentState();
    const ml = createTrainedModels(getMlSamples());
    return res.status(200).json({
      ok: true,
      persistent: hasSupabaseConfig() || hasBlobStorage(),
      storageMode: getStorageMode(),
      supabaseConfigured: hasSupabaseConfig(),
      aiProvider: getAiProviderStatus(),
      mlMetrics: ml.metrics,
      version: state.version,
      updatedAt: state.updatedAt,
      counts: {
        services: state.services.length,
        cleaners: state.cleaners.length,
        orders: state.orders.length,
        customers: state.customers.length,
        vouchers: state.vouchers.length,
      },
    });
  }

  if (route === 'state') {
    if (req.method === 'GET') {
      const state = await loadPersistentState();
      return res.status(200).json(state);
    }

    if (req.method === 'PUT') {
      try {
        const body = await parseBody(req);
        const current = await loadPersistentState();
        const base = createInitialState();
        const next = {
          ...base,
          cleaners: Array.isArray(body.cleaners) ? body.cleaners : current.cleaners,
          orders: Array.isArray(body.orders) ? body.orders : current.orders,
          services:
            Array.isArray(body.services) && body.services.length > 0
              ? body.services
              : current.services,
          vouchers: Array.isArray(body.vouchers) ? body.vouchers : current.vouchers,
          rewards: Array.isArray(body.rewards) ? body.rewards : current.rewards,
          aqiConfig: body.aqiConfig || current.aqiConfig,
          payouts: Array.isArray(body.payouts) ? body.payouts : current.payouts,
          bulkOrders: Array.isArray(body.bulkOrders) ? body.bulkOrders : current.bulkOrders,
          incidents: Array.isArray(body.incidents) ? body.incidents : current.incidents,
          customers: Array.isArray(body.customers) ? body.customers : current.customers,
          tickets: Array.isArray(body.tickets) ? body.tickets : current.tickets,
          auditLogs: Array.isArray(body.auditLogs) ? body.auditLogs : current.auditLogs,
          version: current.version,
        };
        const saved = await savePersistentState(next, { bumpVersion: true });
        return res.status(200).json({ ok: true, version: saved.version, updatedAt: saved.updatedAt });
      } catch (e) {
        return res.status(400).json({ ok: false, error: String(e.message || e) });
      }
    }

    return res.status(405).json({ ok: false, error: 'Method not allowed' });
  }

  if (route === 'action') {
    if (req.method !== 'POST') {
      return res.status(405).json({ ok: false, error: 'Method not allowed' });
    }
    try {
      const body = await parseBody(req);
      const before = await loadPersistentState();
      const prevVersion = Number(before.version) || 0;
      const prevUpdatedAt = String(before.updatedAt || '');
      const result = applyAction(body.type, body.payload || {});
      const current = getState();
      const changed =
        Number(current.version) !== prevVersion ||
        String(current.updatedAt || '') !== prevUpdatedAt;
      if (result.ok !== false && changed) {
        await savePersistentState(current, {
          bumpVersion: false,
          resetTables: body.type === 'RESET_ALL',
        });
      }
      return res.status(result.ok === false ? 400 : 200).json(result);
    } catch (e) {
      return res.status(400).json({ ok: false, error: String(e.message || e) });
    }
  }

  if (route === 'ml') {
    await loadPersistentState();
    const engine = createTrainedModels(getMlSamples());
    if (req.method === 'GET') {
      return res.status(200).json({ ok: true, metrics: engine.metrics });
    }
    if (req.method === 'POST') {
      try {
        const body = await parseBody(req);
        const task = String(body.task || 'predict_duration');
        if (task === 'predict_duration') {
          return res.status(200).json({ ok: true, result: engine.predictDuration(body.input || body) });
        }
        if (task === 'predict_cancel_risk') {
          return res.status(200).json({ ok: true, result: engine.predictCancelRisk(body.input || body) });
        }
        if (task === 'classify_ticket') {
          return res.status(200).json({ ok: true, result: engine.classifyTicket(body.text || '') });
        }
        return res.status(400).json({ ok: false, error: `Unknown ML task: ${task}` });
      } catch (e) {
        return res.status(400).json({ ok: false, error: String(e.message || e) });
      }
    }
    return res.status(405).json({ ok: false, error: 'Method not allowed' });
  }

  if (route === 'ai') {
    if (req.method === 'GET') {
      return res.status(200).json({ ok: true, ...getAiProviderStatus() });
    }
    if (req.method !== 'POST') {
      return res.status(405).json({ ok: false, error: 'Method not allowed' });
    }
    try {
      const body = await parseBody(req);
      const output = await runAiAnalysis({
        mode: body.mode || 'clean_scan',
        promptText: body.prompt || body.text || body.description || '',
        location: body.location || '',
      });
      return res.status(200).json({ ok: true, ...output });
    } catch (e) {
      const status = Number(e?.statusCode) || 500;
      return res.status(status).json({ ok: false, error: String(e.message || e) });
    }
  }

  return res.status(404).json({ ok: false, error: `Unknown API route: ${route}` });
}

import {
  applyAction,
  createInitialState,
  getState,
  hasBlobStorage,
  loadPersistentState,
  parseBody,
  savePersistentState,
  setCors,
} from './_store.mjs';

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
    return res.status(200).json({
      ok: true,
      persistent: hasBlobStorage(),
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
        await savePersistentState(current, { bumpVersion: false });
      }
      return res.status(result.ok === false ? 400 : 200).json(result);
    } catch (e) {
      return res.status(400).json({ ok: false, error: String(e.message || e) });
    }
  }

  return res.status(404).json({ ok: false, error: `Unknown API route: ${route}` });
}

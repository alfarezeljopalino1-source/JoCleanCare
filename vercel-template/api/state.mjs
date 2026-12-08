import { createInitialState, getState, parseBody, setCors, setState } from './_store.mjs';

export default async function handler(req, res) {
  setCors(res);
  if (req.method === 'OPTIONS') return res.status(204).end();

  if (req.method === 'GET') {
    return res.status(200).json(getState());
  }

  if (req.method === 'PUT') {
    try {
      const body = await parseBody(req);
      const current = getState();
      const base = createInitialState();
      const next = setState({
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
      });
      return res.status(200).json({ ok: true, version: next.version, updatedAt: next.updatedAt });
    } catch (e) {
      return res.status(400).json({ ok: false, error: String(e.message || e) });
    }
  }

  return res.status(405).json({ ok: false, error: 'Method not allowed' });
}

import { getState, setCors } from './_store.mjs';

export default function handler(req, res) {
  setCors(res);
  if (req.method === 'OPTIONS') return res.status(204).end();
  const state = getState();
  return res.status(200).json({
    ok: true,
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

import { applyAction, parseBody, setCors } from './_store.mjs';

export default async function handler(req, res) {
  setCors(res);
  if (req.method === 'OPTIONS') return res.status(204).end();
  if (req.method !== 'POST') {
    return res.status(405).json({ ok: false, error: 'Method not allowed' });
  }

  try {
    const body = await parseBody(req);
    const result = applyAction(body.type, body.payload || {});
    return res.status(result.ok === false ? 400 : 200).json(result);
  } catch (e) {
    return res.status(400).json({ ok: false, error: String(e.message || e) });
  }
}

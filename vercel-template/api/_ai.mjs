// Integrasi AI API Nyata (Gemini / Groq / OpenAI) lewat Serverless Function agar API key aman di Vercel.

const SERVICES_CONTEXT = `
Daftar 7 layanan resmi JoCleanCare (area DI Yogyakarta: Sleman, Kota Yogyakarta, Bantul, Kulon Progo):
1. Pembersihan Kamar Kos (Rp 35.000 per kamar, ~1.5 jam)
2. Pembersihan Rumah Tingkat / Keluarga (Rp 85.000 per paket, ~3.5 jam)
3. Deep Cleaning Ekstra Higienis (Rp 120.000 per ruang, ~4.5 jam)
4. Pindahan Kos / Rumah (Move-in / Move-out) (Rp 120.000 per unit, ~5 jam)
5. Cuci AC & Alat Elektronik Rumah (Rp 65.000 per unit, ~1.5 jam)
6. Setrika Rapi Express (Rp 30.000 per keranjang, ~1.5 jam)
7. Vakum Hydro Tungau Kasur & Sofa (Rp 60.000 per item, ~1.5 jam)
`.trim();

function buildPrompt(mode, input, extra = {}) {
  if (mode === 'clean_scan') {
    return `
Anda adalah AI Hygiene & Cleaning Inspector JoCleanCare Yogyakarta.
${SERVICES_CONTEXT}

Analisis kondisi ruangan/noda berikut: "${input}"
Lokasi/konteks tambahan: "${extra.location || 'DI Yogyakarta'}"

Kembalikan HANYA JSON valid (tanpa markdown code fence) dengan schema:
{
  "detectedProblem": "ringkasan masalah kebersihan spesifik Bahasa Indonesia (1-2 kalimat)",
  "stainScore": "Ringan (Grade A) | Sedang (Grade B) | Berat (Grade C)",
  "chemicalRecommendation": "jenis cairan/alat aman & takaran ml",
  "recommendedPackage": "pilih salah satu nama layanan resmi JoCleanCare yang paling cocok",
  "estimatedAreaM2": angka integer (contoh 18),
  "durationText": "estimasi durasi mis. 1 Jam 45 Menit",
  "price": angka integer rupiah tanpa titik (contoh 65000),
  "tags": ["3 label deteksi singkat mis. Kerak Kalsium 92%"],
  "confidence": angka desimal 85.0-98.0
}
`.trim();
  }

  if (mode === 'voice_extract') {
    return `
Anda adalah AI Smart Booking Parser JoCleanCare Yogyakarta.
${SERVICES_CONTEXT}

Ekstrak permintaan booking berbahasa Indonesia santai berikut menjadi pesanan terstruktur:
"${input}"

Kembalikan HANYA JSON valid (tanpa markdown code fence) dengan schema:
{
  "address": "alamat / area di Yogyakarta yang disebut (atau 'Area Sleman, DI Yogyakarta' jika tidak spesifik)",
  "service": "nama layanan resmi JoCleanCare yang paling sesuai",
  "time": "waktu yang diinginkan (mis. 'Hari ini, 14:00 WIB' atau 'Besok pagi, 09:00 WIB')",
  "estimatedPrice": angka integer harga layanan dalam rupiah,
  "estimatedDuration": "mis. 1 Jam 30 Menit",
  "areaM2": angka integer estimasi luas m2 (default 18),
  "notes": "catatan teknis singkat untuk mitra cleaner"
}
`.trim();
  }

  return `
Anda adalah AI Asisten Kebersihan JoCleanCare (area Yogyakarta).
${SERVICES_CONTEXT}

Pertanyaan pelanggan: "${input}"
Jawab singkat, ramah, jelas dalam Bahasa Indonesia (maksimal 4 kalimat) dan rekomendasikan paket layanan yang paling relevan.
Kembalikan HANYA JSON valid: { "reply": "isi jawaban", "recommendedPackage": "nama layanan" }.
`.trim();
}

function parseJsonSafe(rawText) {
  const cleaned = String(rawText || '')
    .trim()
    .replace(/^```json\s*/i, '')
    .replace(/^```\s*/i, '')
    .replace(/```$/i, '')
    .trim();
  return JSON.parse(cleaned);
}

async function callGemini(prompt, apiKey) {
  const model = process.env.GEMINI_MODEL || 'gemini-3.5-flash-lite';
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${encodeURIComponent(apiKey)}`;
  const res = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      contents: [{ role: 'user', parts: [{ text: prompt }] }],
      generationConfig: {
        temperature: 0.2,
        responseMimeType: 'application/json',
      },
    }),
  });
  const json = await res.json();
  if (!res.ok) {
    throw new Error(json?.error?.message || `Gemini HTTP ${res.status}`);
  }
  const text = json?.candidates?.[0]?.content?.parts?.[0]?.text || '';
  return { provider: `gemini (${model})`, data: parseJsonSafe(text) };
}

async function callOpenAiCompatible({ url, apiKey, model, providerLabel, prompt }) {
  const res = await fetch(url, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${apiKey}`,
    },
    body: JSON.stringify({
      model,
      temperature: 0.2,
      response_format: { type: 'json_object' },
      messages: [
        { role: 'system', content: 'Anda adalah asisten JSON JoCleanCare. Selalu jawab dalam JSON valid.' },
        { role: 'user', content: prompt },
      ],
    }),
  });
  const json = await res.json();
  if (!res.ok) {
    throw new Error(json?.error?.message || `${providerLabel} HTTP ${res.status}`);
  }
  const text = json?.choices?.[0]?.message?.content || '';
  return { provider: `${providerLabel} (${model})`, data: parseJsonSafe(text) };
}

function envTrim(name) {
  return String(process.env[name] || '').trim();
}

export function getAiProviderStatus() {
  if (envTrim('GEMINI_API_KEY')) return { configured: true, provider: 'gemini' };
  if (envTrim('GROQ_API_KEY')) return { configured: true, provider: 'groq' };
  if (envTrim('OPENAI_API_KEY')) return { configured: true, provider: 'openai' };
  return { configured: false, provider: null };
}

export async function runAiAnalysis({ mode = 'clean_scan', promptText = '', location = '' }) {
  const cleanInput = String(promptText || '').trim();
  if (!cleanInput) {
    throw new Error('Deskripsi / prompt wajib diisi.');
  }

  const prompt = buildPrompt(mode, cleanInput, { location });
  const geminiKey = envTrim('GEMINI_API_KEY');
  const groqKey = envTrim('GROQ_API_KEY');
  const openaiKey = envTrim('OPENAI_API_KEY');

  if (geminiKey) {
    return await callGemini(prompt, geminiKey);
  }
  if (groqKey) {
    return await callOpenAiCompatible({
      url: 'https://api.groq.com/openai/v1/chat/completions',
      apiKey: groqKey,
      model: envTrim('GROQ_MODEL') || 'llama-3.3-70b-versatile',
      providerLabel: 'groq',
      prompt,
    });
  }
  if (openaiKey) {
    return await callOpenAiCompatible({
      url: 'https://api.openai.com/v1/chat/completions',
      apiKey: openaiKey,
      model: envTrim('OPENAI_MODEL') || 'gpt-4o-mini',
      providerLabel: 'openai',
      prompt,
    });
  }

  const err = new Error('AI API key (GEMINI_API_KEY / GROQ_API_KEY / OPENAI_API_KEY) belum dikonfigurasi di environment Vercel.');
  err.statusCode = 503;
  throw err;
}

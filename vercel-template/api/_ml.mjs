// JoCleanCare Machine Learning Engine (Multiple Linear Regression OLS, Logistic Regression, Multinomial Naive Bayes)

export const DEFAULT_ML_SAMPLES = [
  { areaM2: 12, propertyTypeIndex: 0, stainLevelIndex: 0, furnishingIndex: 0, hasBathroom: 0, cleanersCount: 1, leadTimeHours: 24, priceIdr: 35000, isWeekend: 0, actualDurationMin: 42, wasCancelled: 0 },
  { areaM2: 14, propertyTypeIndex: 0, stainLevelIndex: 0, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 18, priceIdr: 55000, isWeekend: 0, actualDurationMin: 68, wasCancelled: 0 },
  { areaM2: 16, propertyTypeIndex: 0, stainLevelIndex: 1, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 10, priceIdr: 65000, isWeekend: 1, actualDurationMin: 82, wasCancelled: 0 },
  { areaM2: 18, propertyTypeIndex: 0, stainLevelIndex: 1, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 2, priceIdr: 75000, isWeekend: 1, actualDurationMin: 98, wasCancelled: 1 },
  { areaM2: 20, propertyTypeIndex: 1, stainLevelIndex: 0, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 36, priceIdr: 65000, isWeekend: 0, actualDurationMin: 80, wasCancelled: 0 },
  { areaM2: 22, propertyTypeIndex: 1, stainLevelIndex: 1, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 12, priceIdr: 80000, isWeekend: 0, actualDurationMin: 96, wasCancelled: 0 },
  { areaM2: 24, propertyTypeIndex: 1, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 3, priceIdr: 110000, isWeekend: 1, actualDurationMin: 134, wasCancelled: 1 },
  { areaM2: 28, propertyTypeIndex: 1, stainLevelIndex: 1, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 48, priceIdr: 90000, isWeekend: 0, actualDurationMin: 118, wasCancelled: 0 },
  { areaM2: 32, propertyTypeIndex: 1, stainLevelIndex: 2, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 2.5, priceIdr: 115000, isWeekend: 0, actualDurationMin: 138, wasCancelled: 1 },
  { areaM2: 35, propertyTypeIndex: 2, stainLevelIndex: 0, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 72, priceIdr: 85000, isWeekend: 0, actualDurationMin: 112, wasCancelled: 0 },
  { areaM2: 42, propertyTypeIndex: 2, stainLevelIndex: 1, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 20, priceIdr: 110000, isWeekend: 1, actualDurationMin: 145, wasCancelled: 0 },
  { areaM2: 48, propertyTypeIndex: 2, stainLevelIndex: 1, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 4, priceIdr: 125000, isWeekend: 1, actualDurationMin: 168, wasCancelled: 1 },
  { areaM2: 54, propertyTypeIndex: 2, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 24, priceIdr: 160000, isWeekend: 0, actualDurationMin: 185, wasCancelled: 0 },
  { areaM2: 60, propertyTypeIndex: 2, stainLevelIndex: 1, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 16, priceIdr: 145000, isWeekend: 0, actualDurationMin: 172, wasCancelled: 0 },
  { areaM2: 68, propertyTypeIndex: 3, stainLevelIndex: 1, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 30, priceIdr: 170000, isWeekend: 0, actualDurationMin: 198, wasCancelled: 0 },
  { areaM2: 75, propertyTypeIndex: 3, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 1.5, priceIdr: 210000, isWeekend: 1, actualDurationMin: 248, wasCancelled: 1 },
  { areaM2: 82, propertyTypeIndex: 3, stainLevelIndex: 1, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 40, priceIdr: 195000, isWeekend: 0, actualDurationMin: 232, wasCancelled: 0 },
  { areaM2: 90, propertyTypeIndex: 3, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 5, priceIdr: 235000, isWeekend: 1, actualDurationMin: 276, wasCancelled: 1 },
  { areaM2: 15, propertyTypeIndex: 0, stainLevelIndex: 2, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 6, priceIdr: 75000, isWeekend: 0, actualDurationMin: 94, wasCancelled: 0 },
  { areaM2: 19, propertyTypeIndex: 0, stainLevelIndex: 1, furnishingIndex: 0, hasBathroom: 0, cleanersCount: 1, leadTimeHours: 30, priceIdr: 45000, isWeekend: 0, actualDurationMin: 56, wasCancelled: 0 },
  { areaM2: 26, propertyTypeIndex: 1, stainLevelIndex: 0, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 14, priceIdr: 80000, isWeekend: 1, actualDurationMin: 95, wasCancelled: 0 },
  { areaM2: 30, propertyTypeIndex: 1, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 1, priceIdr: 115000, isWeekend: 1, actualDurationMin: 146, wasCancelled: 1 },
  { areaM2: 40, propertyTypeIndex: 2, stainLevelIndex: 0, furnishingIndex: 0, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 28, priceIdr: 90000, isWeekend: 0, actualDurationMin: 108, wasCancelled: 0 },
  { areaM2: 46, propertyTypeIndex: 2, stainLevelIndex: 2, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 12, priceIdr: 140000, isWeekend: 0, actualDurationMin: 166, wasCancelled: 0 },
  { areaM2: 52, propertyTypeIndex: 2, stainLevelIndex: 1, furnishingIndex: 2, hasBathroom: 0, cleanersCount: 2, leadTimeHours: 3, priceIdr: 120000, isWeekend: 1, actualDurationMin: 134, wasCancelled: 1 },
  { areaM2: 65, propertyTypeIndex: 3, stainLevelIndex: 0, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 48, priceIdr: 150000, isWeekend: 0, actualDurationMin: 174, wasCancelled: 0 },
  { areaM2: 72, propertyTypeIndex: 3, stainLevelIndex: 1, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 2, priceIdr: 185000, isWeekend: 1, actualDurationMin: 218, wasCancelled: 1 },
  { areaM2: 85, propertyTypeIndex: 3, stainLevelIndex: 2, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 22, priceIdr: 215000, isWeekend: 0, actualDurationMin: 245, wasCancelled: 0 },
  { areaM2: 10, propertyTypeIndex: 0, stainLevelIndex: 0, furnishingIndex: 0, hasBathroom: 0, cleanersCount: 1, leadTimeHours: 16, priceIdr: 30000, isWeekend: 0, actualDurationMin: 38, wasCancelled: 0 },
  { areaM2: 25, propertyTypeIndex: 0, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 2.5, priceIdr: 95000, isWeekend: 0, actualDurationMin: 124, wasCancelled: 1 },
  { areaM2: 50, propertyTypeIndex: 2, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 26, priceIdr: 155000, isWeekend: 0, actualDurationMin: 180, wasCancelled: 0 },
  { areaM2: 95, propertyTypeIndex: 3, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 1.5, priceIdr: 250000, isWeekend: 1, actualDurationMin: 290, wasCancelled: 1 },
];

function solveLinearSystem(matrix, rhs) {
  const n = rhs.length;
  const aug = matrix.map((row, i) => [...row, rhs[i]]);
  for (let col = 0; col < n; col++) {
    let pivot = col;
    for (let row = col + 1; row < n; row++) {
      if (Math.abs(aug[row][col]) > Math.abs(aug[pivot][col])) pivot = row;
    }
    [aug[col], aug[pivot]] = [aug[pivot], aug[col]];
    const div = Math.abs(aug[col][col]) < 1e-12 ? 1e-12 : aug[col][col];
    for (let j = col; j <= n; j++) aug[col][j] /= div;
    for (let row = 0; row < n; row++) {
      if (row === col) continue;
      const factor = aug[row][col];
      for (let j = col; j <= n; j++) aug[row][j] -= factor * aug[col][j];
    }
  }
  return aug.map((row) => row[n]);
}

function sigmoid(z) {
  const clamped = Math.max(-30, Math.min(30, z));
  return 1 / (1 + Math.exp(-clamped));
}

function tokenize(text) {
  return String(text || '')
    .toLowerCase()
    .replace(/[^a-z0-9\s]/g, ' ')
    .split(/\s+/)
    .filter((w) => w.length >= 2);
}

const NB_CORPUS = {
  Jadwal: [
    'ubah jadwal pembersihan jam 2 siang besok',
    'mitra terlambat datang macet reschedule waktu',
    'ganti tanggal booking senin pagi jam sembilan',
    'apakah jadwal hari ini bentrok bisa dimajukan',
    'pesan dadakan sore ini jam berapa petugas tiba',
  ],
  Layanan: [
    'paket pembersihan kamar kos dan kamar mandi kerak',
    'apakah bawa vacuum tungau kasur dan cairan chemical',
    'cuci ac rumah tingkat dan setrika baju express',
    'deep cleaning dapur berminyak pindahan kontrakan',
    'durasi kerja berapa lama untuk dua lantai',
  ],
  Pembayaran: [
    'pembayaran qris gopay virtual account bca gagal',
    'kapan refund dana masuk rekening saya',
    'kode voucher promo diskon tidak bisa dipakai checkout',
    'invoice lunas xendit tapi status masih belum bayar',
    'biaya tambahan atau harga total berapa rupiah',
  ],
  Keluhan: [
    'hasil kurang bersih masih ada noda debu lantai',
    'klaim garansi bersihkan ulang reclean ruangan',
    'petugas tidak ramah atau batal sepihak komplain',
    'komplain kerak kamar mandi belum hilang sempurna',
    'kerusakan barang saat pembersihan laporan insiden',
  ],
};

export function createTrainedModels(samples = DEFAULT_ML_SAMPLES) {
  const dataset = Array.isArray(samples) && samples.length >= 6 ? samples : DEFAULT_ML_SAMPLES;

  // 1. Multiple Linear Regression (OLS Normal Equation)
  const dim = 6;
  const xtx = Array.from({ length: dim }, () => Array(dim).fill(0));
  const xty = Array(dim).fill(0);
  const featDur = (s) => [
    1,
    Number(s.areaM2 ?? s.area_m2 ?? 18),
    Number(s.propertyTypeIndex ?? s.property_type_idx ?? 0),
    Number(s.stainLevelIndex ?? s.stain_level_idx ?? 1),
    Number(s.furnishingIndex ?? s.furnishing_idx ?? 1),
    Number(s.hasBathroom ?? s.has_bathroom ?? 1),
  ];

  for (const s of dataset) {
    const x = featDur(s);
    const y = Number(s.actualDurationMin ?? s.actual_duration_min ?? 60);
    for (let i = 0; i < dim; i++) {
      xty[i] += x[i] * y;
      for (let j = 0; j < dim; j++) xtx[i][j] += x[i] * x[j];
    }
  }
  for (let i = 1; i < dim; i++) xtx[i][i] += 1e-4;
  const lrWeights = solveLinearSystem(xtx, xty);

  const ys = dataset.map((s) => Number(s.actualDurationMin ?? s.actual_duration_min ?? 60));
  const meanY = ys.reduce((a, b) => a + b, 0) / dataset.length;
  let ssRes = 0;
  let ssTot = 0;
  let absErr = 0;
  dataset.forEach((s, idx) => {
    const x = featDur(s);
    const pred = lrWeights.reduce((acc, w, i) => acc + w * x[i], 0);
    const err = ys[idx] - pred;
    ssRes += err * err;
    ssTot += (ys[idx] - meanY) ** 2;
    absErr += Math.abs(err);
  });
  const rSquared = ssTot > 0 ? Math.max(0, Math.min(1, 1 - ssRes / ssTot)) : 0;
  const maeMinutes = absErr / dataset.length;

  // 2. Logistic Regression (Gradient Descent)
  const logDim = 5;
  const logWeights = Array(logDim).fill(0);
  const featLog = (s) => [
    1,
    Math.max(0, Math.min(72, Number(s.leadTimeHours ?? s.lead_time_hours ?? 12))) / 24,
    Number(s.priceIdr ?? s.price_idr ?? 65000) / 100000,
    Number(s.stainLevelIndex ?? s.stain_level_idx ?? 1) / 2,
    Number(s.isWeekend ?? s.is_weekend ?? 0),
  ];

  for (let epoch = 0; epoch < 500; epoch++) {
    const grad = Array(logDim).fill(0);
    for (const s of dataset) {
      const x = featLog(s);
      const y = Number(s.wasCancelled ?? s.was_cancelled ?? 0);
      const z = logWeights.reduce((acc, w, i) => acc + w * x[i], 0);
      const err = sigmoid(z) - y;
      for (let i = 0; i < logDim; i++) grad[i] += err * x[i];
    }
    for (let i = 0; i < logDim; i++) {
      const reg = i === 0 ? 0 : 0.01 * logWeights[i];
      logWeights[i] -= 0.25 * (grad[i] / dataset.length + reg);
    }
  }

  let logCorrect = 0;
  for (const s of dataset) {
    const x = featLog(s);
    const prob = sigmoid(logWeights.reduce((acc, w, i) => acc + w * x[i], 0));
    if ((prob >= 0.5 ? 1 : 0) === Number(s.wasCancelled ?? s.was_cancelled ?? 0)) logCorrect++;
  }
  const logAccuracy = logCorrect / dataset.length;

  // 3. Multinomial Naive Bayes
  const nbVocab = new Set();
  const nbCounts = {};
  const nbTotals = {};
  const nbDocCounts = {};
  let totalDocs = 0;

  for (const [cls, docs] of Object.entries(NB_CORPUS)) {
    nbCounts[cls] = {};
    nbTotals[cls] = 0;
    nbDocCounts[cls] = docs.length;
    totalDocs += docs.length;
    for (const doc of docs) {
      for (const tok of tokenize(doc)) {
        nbVocab.add(tok);
        nbCounts[cls][tok] = (nbCounts[cls][tok] || 0) + 1;
        nbTotals[cls] += 1;
      }
    }
  }

  return {
    metrics: {
      sampleCount: dataset.length,
      linearRegression: {
        algorithm: 'Multiple Linear Regression (OLS Normal Equation)',
        rSquared: Number(rSquared.toFixed(4)),
        maeMinutes: Number(maeMinutes.toFixed(2)),
        weights: lrWeights.map((w) => Number(w.toFixed(4))),
      },
      logisticRegression: {
        algorithm: 'Logistic Regression (Binary Cross-Entropy)',
        accuracy: Number(logAccuracy.toFixed(4)),
        weights: logWeights.map((w) => Number(w.toFixed(4))),
      },
      naiveBayes: {
        algorithm: 'Multinomial Naive Bayes (Laplace Smoothing)',
        classes: Object.keys(NB_CORPUS),
        vocabSize: nbVocab.size,
      },
    },
    predictDuration(input = {}) {
      const x = featDur(input);
      const raw = lrWeights.reduce((acc, w, i) => acc + w * x[i], 0);
      return {
        predictedMinutes: Math.max(30, Math.min(360, Math.round(raw))),
        rSquared: Number(rSquared.toFixed(4)),
        maeMinutes: Number(maeMinutes.toFixed(2)),
        sampleCount: dataset.length,
      };
    },
    predictCancelRisk(input = {}) {
      const x = featLog(input);
      const prob = sigmoid(logWeights.reduce((acc, w, i) => acc + w * x[i], 0));
      const label = prob >= 0.6 ? 'Tinggi' : prob >= 0.35 ? 'Sedang' : 'Rendah';
      return {
        probability: Number(prob.toFixed(4)),
        label,
        modelAccuracy: Number(logAccuracy.toFixed(4)),
      };
    },
    classifyTicket(text = '') {
      const tokens = tokenize(text);
      const vocabSize = Math.max(1, nbVocab.size);
      const logProbs = {};
      for (const cls of Object.keys(nbDocCounts)) {
        let lp = Math.log(nbDocCounts[cls] / Math.max(1, totalDocs));
        const denom = nbTotals[cls] + vocabSize;
        for (const tok of tokens) {
          lp += Math.log(((nbCounts[cls][tok] || 0) + 1) / denom);
        }
        logProbs[cls] = lp;
      }
      const maxLog = Math.max(...Object.values(logProbs));
      let sumExp = 0;
      const expScores = {};
      for (const [cls, lp] of Object.entries(logProbs)) {
        const v = Math.exp(lp - maxLog);
        expScores[cls] = v;
        sumExp += v;
      }
      let bestClass = 'Layanan';
      let bestProb = 0;
      const scores = {};
      for (const [cls, v] of Object.entries(expScores)) {
        const p = sumExp > 0 ? v / sumExp : 0.25;
        scores[cls] = Number(p.toFixed(4));
        if (p > bestProb) {
          bestProb = p;
          bestClass = cls;
        }
      }
      return { category: bestClass, confidence: Number(bestProb.toFixed(4)), scores };
    },
  };
}

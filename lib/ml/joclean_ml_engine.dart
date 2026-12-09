import 'dart:math';

/// Data historis pembersihan area Yogyakarta untuk melatih model Regresi & Klasifikasi.
class CleaningTrainingSample {
  final double areaM2;
  final int propertyTypeIndex; // 0: Kos, 1: Studio, 2: Rumah 1L, 3: Rumah 2L
  final int stainLevelIndex; // 0: Ringan, 1: Sedang, 2: Berat
  final int furnishingIndex; // 0: Kosong, 1: Standar, 2: Padat
  final int hasBathroom; // 0 atau 1
  final int cleanersCount;
  final double leadTimeHours;
  final int priceIdr;
  final int isWeekend;
  final double actualDurationMin;
  final int wasCancelled;

  const CleaningTrainingSample({
    required this.areaM2,
    required this.propertyTypeIndex,
    required this.stainLevelIndex,
    required this.furnishingIndex,
    required this.hasBathroom,
    required this.cleanersCount,
    required this.leadTimeHours,
    required this.priceIdr,
    required this.isWeekend,
    required this.actualDurationMin,
    required this.wasCancelled,
  });
}

class DurationPredictionResult {
  final int predictedMinutes;
  final double rSquared;
  final double maeMinutes;
  final int trainingSampleCount;
  final List<double> weights;

  const DurationPredictionResult({
    required this.predictedMinutes,
    required this.rSquared,
    required this.maeMinutes,
    required this.trainingSampleCount,
    required this.weights,
  });
}

class CancelRiskPrediction {
  final double probability;
  final String label; // Rendah | Sedang | Tinggi
  final double modelAccuracy;

  const CancelRiskPrediction({
    required this.probability,
    required this.label,
    required this.modelAccuracy,
  });
}

class TicketClassificationResult {
  final String category; // Jadwal | Layanan | Pembayaran | Keluhan
  final double confidence;
  final Map<String, double> scores;

  const TicketClassificationResult({
    required this.category,
    required this.confidence,
    required this.scores,
  });
}

/// Mesin Machine Learning JoCleanCare (Multiple Linear Regression, Logistic Regression, Multinomial Naive Bayes).
class JoCleanMlEngine {
  JoCleanMlEngine._internal() {
    trainModels(defaultHistoricalSamples);
  }

  static final JoCleanMlEngine instance = JoCleanMlEngine._internal();

  static const List<CleaningTrainingSample> defaultHistoricalSamples = [
    CleaningTrainingSample(areaM2: 12, propertyTypeIndex: 0, stainLevelIndex: 0, furnishingIndex: 0, hasBathroom: 0, cleanersCount: 1, leadTimeHours: 24, priceIdr: 35000, isWeekend: 0, actualDurationMin: 42, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 14, propertyTypeIndex: 0, stainLevelIndex: 0, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 18, priceIdr: 55000, isWeekend: 0, actualDurationMin: 68, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 16, propertyTypeIndex: 0, stainLevelIndex: 1, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 10, priceIdr: 65000, isWeekend: 1, actualDurationMin: 82, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 18, propertyTypeIndex: 0, stainLevelIndex: 1, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 2, priceIdr: 75000, isWeekend: 1, actualDurationMin: 98, wasCancelled: 1),
    CleaningTrainingSample(areaM2: 20, propertyTypeIndex: 1, stainLevelIndex: 0, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 36, priceIdr: 65000, isWeekend: 0, actualDurationMin: 80, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 22, propertyTypeIndex: 1, stainLevelIndex: 1, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 12, priceIdr: 80000, isWeekend: 0, actualDurationMin: 96, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 24, propertyTypeIndex: 1, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 3, priceIdr: 110000, isWeekend: 1, actualDurationMin: 134, wasCancelled: 1),
    CleaningTrainingSample(areaM2: 28, propertyTypeIndex: 1, stainLevelIndex: 1, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 48, priceIdr: 90000, isWeekend: 0, actualDurationMin: 118, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 32, propertyTypeIndex: 1, stainLevelIndex: 2, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 2.5, priceIdr: 115000, isWeekend: 0, actualDurationMin: 138, wasCancelled: 1),
    CleaningTrainingSample(areaM2: 35, propertyTypeIndex: 2, stainLevelIndex: 0, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 72, priceIdr: 85000, isWeekend: 0, actualDurationMin: 112, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 42, propertyTypeIndex: 2, stainLevelIndex: 1, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 20, priceIdr: 110000, isWeekend: 1, actualDurationMin: 145, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 48, propertyTypeIndex: 2, stainLevelIndex: 1, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 4, priceIdr: 125000, isWeekend: 1, actualDurationMin: 168, wasCancelled: 1),
    CleaningTrainingSample(areaM2: 54, propertyTypeIndex: 2, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 24, priceIdr: 160000, isWeekend: 0, actualDurationMin: 185, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 60, propertyTypeIndex: 2, stainLevelIndex: 1, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 16, priceIdr: 145000, isWeekend: 0, actualDurationMin: 172, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 68, propertyTypeIndex: 3, stainLevelIndex: 1, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 30, priceIdr: 170000, isWeekend: 0, actualDurationMin: 198, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 75, propertyTypeIndex: 3, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 1.5, priceIdr: 210000, isWeekend: 1, actualDurationMin: 248, wasCancelled: 1),
    CleaningTrainingSample(areaM2: 82, propertyTypeIndex: 3, stainLevelIndex: 1, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 40, priceIdr: 195000, isWeekend: 0, actualDurationMin: 232, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 90, propertyTypeIndex: 3, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 5, priceIdr: 235000, isWeekend: 1, actualDurationMin: 276, wasCancelled: 1),
    CleaningTrainingSample(areaM2: 15, propertyTypeIndex: 0, stainLevelIndex: 2, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 6, priceIdr: 75000, isWeekend: 0, actualDurationMin: 94, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 19, propertyTypeIndex: 0, stainLevelIndex: 1, furnishingIndex: 0, hasBathroom: 0, cleanersCount: 1, leadTimeHours: 30, priceIdr: 45000, isWeekend: 0, actualDurationMin: 56, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 26, propertyTypeIndex: 1, stainLevelIndex: 0, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 14, priceIdr: 80000, isWeekend: 1, actualDurationMin: 95, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 30, propertyTypeIndex: 1, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 1, priceIdr: 115000, isWeekend: 1, actualDurationMin: 146, wasCancelled: 1),
    CleaningTrainingSample(areaM2: 40, propertyTypeIndex: 2, stainLevelIndex: 0, furnishingIndex: 0, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 28, priceIdr: 90000, isWeekend: 0, actualDurationMin: 108, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 46, propertyTypeIndex: 2, stainLevelIndex: 2, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 12, priceIdr: 140000, isWeekend: 0, actualDurationMin: 166, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 52, propertyTypeIndex: 2, stainLevelIndex: 1, furnishingIndex: 2, hasBathroom: 0, cleanersCount: 2, leadTimeHours: 3, priceIdr: 120000, isWeekend: 1, actualDurationMin: 134, wasCancelled: 1),
    CleaningTrainingSample(areaM2: 65, propertyTypeIndex: 3, stainLevelIndex: 0, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 48, priceIdr: 150000, isWeekend: 0, actualDurationMin: 174, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 72, propertyTypeIndex: 3, stainLevelIndex: 1, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 2, priceIdr: 185000, isWeekend: 1, actualDurationMin: 218, wasCancelled: 1),
    CleaningTrainingSample(areaM2: 85, propertyTypeIndex: 3, stainLevelIndex: 2, furnishingIndex: 1, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 22, priceIdr: 215000, isWeekend: 0, actualDurationMin: 245, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 10, propertyTypeIndex: 0, stainLevelIndex: 0, furnishingIndex: 0, hasBathroom: 0, cleanersCount: 1, leadTimeHours: 16, priceIdr: 30000, isWeekend: 0, actualDurationMin: 38, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 25, propertyTypeIndex: 0, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 1, leadTimeHours: 2.5, priceIdr: 95000, isWeekend: 0, actualDurationMin: 124, wasCancelled: 1),
    CleaningTrainingSample(areaM2: 50, propertyTypeIndex: 2, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 26, priceIdr: 155000, isWeekend: 0, actualDurationMin: 180, wasCancelled: 0),
    CleaningTrainingSample(areaM2: 95, propertyTypeIndex: 3, stainLevelIndex: 2, furnishingIndex: 2, hasBathroom: 1, cleanersCount: 2, leadTimeHours: 1.5, priceIdr: 250000, isWeekend: 1, actualDurationMin: 290, wasCancelled: 1),
  ];

  // Parameter terlatih Multiple Linear Regression
  List<double> _lrWeights = const [];
  double _lrRSquared = 0.0;
  double _lrMaeMinutes = 0.0;
  int _sampleCount = 0;

  // Parameter terlatih Logistic Regression (cancel risk)
  List<double> _logWeights = const [];
  double _logAccuracy = 0.0;

  // Multinomial Naive Bayes corpus & vocabulary
  late Map<String, Map<String, int>> _nbWordCounts;
  late Map<String, int> _nbClassDocCounts;
  late Map<String, int> _nbTotalWordsInClass;
  late Set<String> _nbVocab;

  List<double> get linearRegressionWeights => List.unmodifiable(_lrWeights);
  double get linearRegressionRSquared => _lrRSquared;
  double get linearRegressionMae => _lrMaeMinutes;
  int get trainingSampleCount => _sampleCount;
  double get logisticRegressionAccuracy => _logAccuracy;

  void trainModels(List<CleaningTrainingSample> samples) {
    _sampleCount = samples.length;
    _trainLinearRegression(samples);
    _trainLogisticRegression(samples);
    _trainNaiveBayes();
  }

  List<double> _extractDurationFeatures(
    double areaM2,
    int propertyTypeIndex,
    int stainLevelIndex,
    int furnishingIndex,
    int hasBathroom,
  ) {
    return [
      1.0,
      areaM2,
      propertyTypeIndex.toDouble(),
      stainLevelIndex.toDouble(),
      furnishingIndex.toDouble(),
      hasBathroom.toDouble(),
    ];
  }

  void _trainLinearRegression(List<CleaningTrainingSample> samples) {
    const dim = 6;
    final xtx = List.generate(dim, (_) => List.filled(dim, 0.0));
    final xty = List.filled(dim, 0.0);

    for (final s in samples) {
      final x = _extractDurationFeatures(
        s.areaM2,
        s.propertyTypeIndex,
        s.stainLevelIndex,
        s.furnishingIndex,
        s.hasBathroom,
      );
      for (int i = 0; i < dim; i++) {
        xty[i] += x[i] * s.actualDurationMin;
        for (int j = 0; j < dim; j++) {
          xtx[i][j] += x[i] * x[j];
        }
      }
    }

    // Small Ridge stabilization on non-bias terms for numerical stability
    for (int i = 1; i < dim; i++) {
      xtx[i][i] += 1e-4;
    }

    _lrWeights = _solveLinearSystem(xtx, xty);

    final meanY = samples.fold<double>(0.0, (acc, s) => acc + s.actualDurationMin) /
        max(1, samples.length);
    double ssRes = 0.0;
    double ssTot = 0.0;
    double absErrSum = 0.0;

    for (final s in samples) {
      final x = _extractDurationFeatures(
        s.areaM2,
        s.propertyTypeIndex,
        s.stainLevelIndex,
        s.furnishingIndex,
        s.hasBathroom,
      );
      double pred = 0.0;
      for (int i = 0; i < dim; i++) {
        pred += _lrWeights[i] * x[i];
      }
      final err = s.actualDurationMin - pred;
      ssRes += err * err;
      final diffMean = s.actualDurationMin - meanY;
      ssTot += diffMean * diffMean;
      absErrSum += err.abs();
    }

    _lrRSquared = ssTot > 0 ? (1.0 - (ssRes / ssTot)).clamp(0.0, 1.0) : 0.0;
    _lrMaeMinutes = samples.isNotEmpty ? absErrSum / samples.length : 0.0;
  }

  List<double> _solveLinearSystem(List<List<double>> a, List<double> b) {
    final n = b.length;
    final aug = List.generate(n, (i) => [...a[i], b[i]]);

    for (int col = 0; col < n; col++) {
      int pivot = col;
      for (int row = col + 1; row < n; row++) {
        if (aug[row][col].abs() > aug[pivot][col].abs()) {
          pivot = row;
        }
      }
      final temp = aug[col];
      aug[col] = aug[pivot];
      aug[pivot] = temp;

      final div = aug[col][col].abs() < 1e-12 ? 1e-12 : aug[col][col];
      for (int j = col; j <= n; j++) {
        aug[col][j] /= div;
      }
      for (int row = 0; row < n; row++) {
        if (row == col) continue;
        final factor = aug[row][col];
        for (int j = col; j <= n; j++) {
          aug[row][j] -= factor * aug[col][j];
        }
      }
    }
    return List.generate(n, (i) => aug[i][n]);
  }

  List<double> _extractCancelFeatures(
    double leadTimeHours,
    int priceIdr,
    int stainLevelIndex,
    int isWeekend,
  ) {
    return [
      1.0,
      leadTimeHours.clamp(0.0, 72.0) / 24.0,
      priceIdr.toDouble() / 100000.0,
      stainLevelIndex.toDouble() / 2.0,
      isWeekend.toDouble(),
    ];
  }

  double _sigmoid(double z) {
    final clamped = z.clamp(-30.0, 30.0);
    return 1.0 / (1.0 + exp(-clamped));
  }

  void _trainLogisticRegression(List<CleaningTrainingSample> samples) {
    const dim = 5;
    final weights = List.filled(dim, 0.0);
    const lr = 0.25;
    const epochs = 500;
    final m = max(1, samples.length);

    for (int epoch = 0; epoch < epochs; epoch++) {
      final grad = List.filled(dim, 0.0);
      for (final s in samples) {
        final x = _extractCancelFeatures(
          s.leadTimeHours,
          s.priceIdr,
          s.stainLevelIndex,
          s.isWeekend,
        );
        double z = 0.0;
        for (int i = 0; i < dim; i++) {
          z += weights[i] * x[i];
        }
        final err = _sigmoid(z) - s.wasCancelled;
        for (int i = 0; i < dim; i++) {
          grad[i] += err * x[i];
        }
      }
      for (int i = 0; i < dim; i++) {
        final reg = i == 0 ? 0.0 : 0.01 * weights[i];
        weights[i] -= lr * ((grad[i] / m) + reg);
      }
    }

    _logWeights = weights;
    int correct = 0;
    for (final s in samples) {
      final pred = predictCancelRisk(
        leadTimeHours: s.leadTimeHours,
        priceIdr: s.priceIdr,
        stainLevelIndex: s.stainLevelIndex,
        isWeekend: s.isWeekend == 1,
      );
      final label = pred.probability >= 0.5 ? 1 : 0;
      if (label == s.wasCancelled) correct++;
    }
    _logAccuracy = samples.isNotEmpty ? correct / samples.length : 0.0;
  }

  DurationPredictionResult predictDuration({
    required double areaM2,
    required int propertyTypeIndex,
    required int stainLevelIndex,
    required int furnishingIndex,
    required bool includeBathroom,
  }) {
    final x = _extractDurationFeatures(
      areaM2,
      propertyTypeIndex,
      stainLevelIndex,
      furnishingIndex,
      includeBathroom ? 1 : 0,
    );
    double raw = 0.0;
    for (int i = 0; i < _lrWeights.length; i++) {
      raw += _lrWeights[i] * x[i];
    }
    final minutes = raw.round().clamp(30, 360);
    return DurationPredictionResult(
      predictedMinutes: minutes,
      rSquared: _lrRSquared,
      maeMinutes: _lrMaeMinutes,
      trainingSampleCount: _sampleCount,
      weights: _lrWeights,
    );
  }

  CancelRiskPrediction predictCancelRisk({
    required double leadTimeHours,
    required int priceIdr,
    required int stainLevelIndex,
    required bool isWeekend,
  }) {
    final x = _extractCancelFeatures(
      leadTimeHours,
      priceIdr,
      stainLevelIndex,
      isWeekend ? 1 : 0,
    );
    double z = 0.0;
    for (int i = 0; i < _logWeights.length; i++) {
      z += _logWeights[i] * x[i];
    }
    final prob = _sigmoid(z);
    final label = prob >= 0.6
        ? 'Tinggi'
        : prob >= 0.35
            ? 'Sedang'
            : 'Rendah';
    return CancelRiskPrediction(
      probability: prob,
      label: label,
      modelAccuracy: _logAccuracy,
    );
  }

  void _trainNaiveBayes() {
    const dataset = <String, List<String>>{
      'Jadwal': [
        'ubah jadwal pembersihan jam 2 siang besok',
        'mitra terlambat datang macet reschedule waktu',
        'ganti tanggal booking senin pagi jam sembilan',
        'apakah jadwal hari ini bentrok bisa dimajukan',
        'pesan dadakan sore ini jam berapa petugas tiba',
      ],
      'Layanan': [
        'paket pembersihan kamar kos dan kamar mandi kerak',
        'apakah bawa vacuum tungau kasur dan cairan chemical',
        'cuci ac rumah tingkat dan setrika baju express',
        'deep cleaning dapur berminyak pindahan kontrakan',
        'durasi kerja berapa lama untuk dua lantai',
      ],
      'Pembayaran': [
        'pembayaran qris gopay virtual account bca gagal',
        'kapan refund dana masuk rekening saya',
        'kode voucher promo diskon tidak bisa dipakai checkout',
        'invoice lunas xendit tapi status masih belum bayar',
        'biaya tambahan atau harga total berapa rupiah',
      ],
      'Keluhan': [
        'hasil kurang bersih masih ada noda debu lantai',
        'klaim garansi bersihkan ulang reclean ruangan',
        'petugas tidak ramah atau batal sepihak komplain',
        'komplain kerak kamar mandi belum hilang sempurna',
        'kerusakan barang saat pembersihan laporan insiden',
      ],
    };

    _nbWordCounts = {};
    _nbClassDocCounts = {};
    _nbTotalWordsInClass = {};
    _nbVocab = {};

    for (final entry in dataset.entries) {
      final cls = entry.key;
      _nbWordCounts[cls] = {};
      _nbClassDocCounts[cls] = entry.value.length;
      int totalWords = 0;

      for (final doc in entry.value) {
        for (final token in _tokenize(doc)) {
          _nbVocab.add(token);
          _nbWordCounts[cls]![token] = (_nbWordCounts[cls]![token] ?? 0) + 1;
          totalWords++;
        }
      }
      _nbTotalWordsInClass[cls] = totalWords;
    }
  }

  List<String> _tokenize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 2)
        .toList();
  }

  TicketClassificationResult classifyMessage(String text) {
    final tokens = _tokenize(text);
    final totalDocs = _nbClassDocCounts.values.fold<int>(0, (a, b) => a + b);
    final vocabSize = max(1, _nbVocab.length);
    final logProbs = <String, double>{};

    for (final cls in _nbClassDocCounts.keys) {
      double logP = log((_nbClassDocCounts[cls] ?? 1) / max(1, totalDocs));
      final denom = (_nbTotalWordsInClass[cls] ?? 0) + vocabSize;
      for (final token in tokens) {
        final count = _nbWordCounts[cls]?[token] ?? 0;
        logP += log((count + 1) / denom); // Laplace smoothing alpha=1
      }
      logProbs[cls] = logP;
    }

    final maxLog = logProbs.values.reduce(max);
    final expScores = <String, double>{};
    double sumExp = 0.0;
    for (final e in logProbs.entries) {
      final v = exp(e.value - maxLog);
      expScores[e.key] = v;
      sumExp += v;
    }

    String bestClass = 'Layanan';
    double bestProb = 0.0;
    final probs = <String, double>{};
    for (final e in expScores.entries) {
      final p = sumExp > 0 ? e.value / sumExp : 0.25;
      probs[e.key] = p;
      if (p > bestProb) {
        bestProb = p;
        bestClass = e.key;
      }
    }

    return TicketClassificationResult(
      category: bestClass,
      confidence: bestProb,
      scores: probs,
    );
  }
}

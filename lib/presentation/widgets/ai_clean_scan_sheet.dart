import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../services/ai_service.dart';

class AiCleanScanSheet extends StatefulWidget {
  final Function(String serviceName, int price)? onSelectService;

  const AiCleanScanSheet({super.key, this.onSelectService});

  @override
  State<AiCleanScanSheet> createState() => _AiCleanScanSheetState();
}

class _AiCleanScanSheetState extends State<AiCleanScanSheet> with SingleTickerProviderStateMixin {
  int _selectedScenario = 0;
  bool _isAnalyzing = false;
  bool _analysisComplete = true;
  String? _aiProviderLabel;
  String? _aiStatusWarning;
  Map<String, dynamic>? _liveAiResult;
  final TextEditingController _customPromptController = TextEditingController();

  late AnimationController _scannerAnimCtrl;

  final List<Map<String, dynamic>> _scenarios = [
    {
      'title': 'Kamar Mandi Kerak Porselen',
      'location': 'Kos Putra Jakal KM 5',
      'icon': Icons.bathtub_rounded,
      'detectedProblem': 'Kerak kalsium keras pada keramik & jamur sambungan nat lantai.',
      'confidence': 93.6,
      'stainScore': 'High / Berat (Grade C)',
      'chemicalRecommendation': 'Heavy Acid Degreaser 180ml',
      'recommendedPackage': 'Deep Clean Kamar Mandi Ekstra Kerak',
      'duration': '1 Jam 45 Menit',
      'price': 65000,
      'tags': ['Kalsium Kerak 94%', 'Jamur Nat 88%', 'Wastafel Kusam 81%'],
    },
    {
      'title': 'Kamar Kos Berdebu & Penuh Perabot',
      'location': 'Kosan Pogung Baru UGM',
      'icon': Icons.bed_rounded,
      'detectedProblem': 'Akumulasi debu tebal pada ventilasi, rel jendela, dan belakang lemari.',
      'confidence': 95.2,
      'stainScore': 'Medium / Sedang (Grade B)',
      'chemicalRecommendation': 'Microfiber Multi-Surface Spray 120ml',
      'recommendedPackage': 'Pembersihan Kamar Kos Intensif',
      'duration': '1 Jam 15 Menit',
      'price': 45000,
      'tags': ['Debu Rel Jendela 96%', 'Lantai Kusam 89%', 'Ventilasi 91%'],
    },
    {
      'title': 'Dapur Kontrakan Minyak Menempel',
      'location': 'Kontrakan Seturan Caturtunggal',
      'icon': Icons.kitchen_rounded,
      'detectedProblem': 'Lapisan minyak jenuh di dinding keramik sekitar kompor dan wastafel cuci.',
      'confidence': 91.8,
      'stainScore': 'High / Berat (Grade C+)',
      'chemicalRecommendation': 'Kitchen Degreaser Alkaline 220ml',
      'recommendedPackage': 'Deep Clean Dapur Bersih Tuntas',
      'duration': '2 Jam',
      'price': 85000,
      'tags': ['Minyak Dinding 93%', 'Sink Cuci Berlemak 87%'],
    },
    {
      'title': 'Kasur & Sofa Rawan Tungau',
      'location': 'Kos Mahasiswa Gejayan',
      'icon': Icons.airline_seat_flat_rounded,
      'detectedProblem': 'Indikasi tungau debu & kelembaban tinggi serat kain kasur (musim hujan).',
      'confidence': 94.0,
      'stainScore': 'Allergen Alert (Grade A)',
      'chemicalRecommendation': 'Anti-Allergen Disinfectant Mist',
      'recommendedPackage': 'Vakum Hydro Tungau Kasur & Sofa',
      'duration': '1 Jam',
      'price': 60000,
      'tags': ['Tungau Debu 94%', 'Kelembaban 86%'],
    },
  ];

  @override
  void initState() {
    super.initState();
    _scannerAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _customPromptController.dispose();
    _scannerAnimCtrl.dispose();
    super.dispose();
  }

  Future<void> _runScan(int index, {String? customCondition}) async {
    final preset = _scenarios[index];
    final promptText = (customCondition != null && customCondition.trim().isNotEmpty)
        ? customCondition.trim()
        : '${preset['title']} - ${preset['detectedProblem']}';

    setState(() {
      _selectedScenario = index;
      _isAnalyzing = true;
      _analysisComplete = false;
      _aiStatusWarning = null;
    });

    final res = await AiService().analyzeRoomCondition(
      description: promptText,
      location: preset['location'].toString(),
    );

    if (!mounted) return;
    setState(() {
      _isAnalyzing = false;
      _analysisComplete = true;
      if (res.ok && res.data.isNotEmpty) {
        final d = res.data;
        final rawTags = d['tags'];
        final tagsList = rawTags is List
            ? rawTags.map((e) => e.toString()).take(3).toList()
            : List<String>.from(preset['tags'] as List);
        _liveAiResult = {
          'title': customCondition != null && customCondition.trim().isNotEmpty
              ? 'Analisis Kondisi Kustom'
              : preset['title'],
          'location': preset['location'],
          'icon': preset['icon'],
          'detectedProblem': (d['detectedProblem'] ?? preset['detectedProblem']).toString(),
          'confidence': (d['confidence'] is num) ? (d['confidence'] as num).toDouble() : preset['confidence'],
          'stainScore': (d['stainScore'] ?? preset['stainScore']).toString(),
          'chemicalRecommendation': (d['chemicalRecommendation'] ?? preset['chemicalRecommendation']).toString(),
          'recommendedPackage': (d['recommendedPackage'] ?? preset['recommendedPackage']).toString(),
          'duration': (d['durationText'] ?? preset['duration']).toString(),
          'price': (d['price'] is num) ? (d['price'] as num).round() : preset['price'],
          'tags': tagsList,
        };
        _aiProviderLabel = res.provider ?? 'AI API Aktif';
      } else {
        _liveAiResult = null;
        _aiProviderLabel = null;
        _aiStatusWarning = res.error ?? 'AI API belum aktif; menampilkan preset diagnosa dasar.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final active = _liveAiResult ?? _scenarios[_selectedScenario];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.slate200,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.document_scanner_rounded,
                    color: Color(0xFF0284C7),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'AI CleanScan (Computer Vision)',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                        ),
                      ),
                      Text(
                        'Deteksi noda & keparahan kerak secara otomatis lewat foto',
                        style: AppTypography.caption.copyWith(color: AppColors.slate500),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: AppColors.slate400),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Scenario Picker Pills
            const Text(
              'Pilih Sampel Foto Ruangan / Hasil Jepretan Kamera:',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.slate800),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_scenarios.length, (idx) {
                  final isSelected = _selectedScenario == idx;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: Icon(
                        _scenarios[idx]['icon'] as IconData,
                        size: 16,
                        color: isSelected ? Colors.white : const Color(0xFF0F766E),
                      ),
                      label: Text(_scenarios[idx]['title'].toString()),
                      selected: isSelected,
                      selectedColor: const Color(0xFF0F766E),
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : AppColors.slate700,
                      ),
                      backgroundColor: AppColors.slate50,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: isSelected ? const Color(0xFF0F766E) : AppColors.slate200,
                        ),
                      ),
                      onSelected: (val) {
                        if (val) _runScan(idx);
                      },
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 14),

            // Custom AI Diagnosis Input (Live AI API)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _customPromptController,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (val) => _runScan(_selectedScenario, customCondition: val),
                    style: const TextStyle(fontSize: 12.5),
                    decoration: InputDecoration(
                      hintText: 'Ceritakan kondisi ruangan/noda lu sendiri ke AI...',
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isAnalyzing
                      ? null
                      : () => _runScan(_selectedScenario, customCondition: _customPromptController.text),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  child: const Text('Tanya AI', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            if (_aiStatusWarning != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Text(
                  _aiStatusWarning!,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF92400E)),
                ),
              ),
            ],
            const SizedBox(height: 12),

            // Simulated Camera / Scanner Viewport
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 175,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: Stack(
                    children: [
                      // Background grid lines (CV style)
                      Positioned.fill(
                        child: Opacity(
                          opacity: 0.15,
                          child: CustomPaint(
                            painter: _ScannerGridPainter(),
                          ),
                        ),
                      ),
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              active['icon'] as IconData,
                              size: 48,
                              color: const Color(0xFF38BDF8).withOpacity(0.8),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              active['title'].toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              active['location'].toString(),
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Bounding tags overlay
                      if (_analysisComplete && !_isAnalyzing)
                        Positioned(
                          bottom: 12,
                          left: 12,
                          right: 12,
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: (active['tags'] as List<String>).map((tag) {
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0284C7).withOpacity(0.35),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: const Color(0xFF38BDF8), width: 0.8),
                                ),
                                child: Text(
                                  tag,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFE0F2FE),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  ),
                ),
                // Animated Scanning Laser Bar
                if (_isAnalyzing)
                  AnimatedBuilder(
                    animation: _scannerAnimCtrl,
                    builder: (context, child) {
                      return Positioned(
                        top: 20 + (_scannerAnimCtrl.value * 135),
                        left: 16,
                        right: 16,
                        child: Container(
                          height: 3,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Colors.transparent, Color(0xFF38BDF8), Colors.transparent],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF38BDF8).withOpacity(0.8),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Result Analysis Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.slate200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(Icons.verified_rounded, size: 16, color: Color(0xFF0F766E)),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                _aiProviderLabel != null ? 'DIAGNOSA AI ($_aiProviderLabel)' : 'HASIL DIAGNOSA',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F766E),
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Confidence: ${active['confidence']}%',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    active['detectedProblem'].toString(),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.slate800,
                      height: 1.35,
                    ),
                  ),
                  const Divider(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Rekomendasi Paket:', style: TextStyle(fontSize: 11, color: AppColors.slate500)),
                            const SizedBox(height: 2),
                            Text(
                              active['recommendedPackage'].toString(),
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.slate900),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Tarif Transparan:', style: TextStyle(fontSize: 11, color: AppColors.slate500)),
                          const SizedBox(height: 2),
                          Text(
                            'Rp ${(active['price'] as num).round().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F766E)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, size: 14, color: AppColors.slate400),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Durasi: ${active['duration']}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: AppColors.slate600),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.science_outlined, size: 14, color: AppColors.slate400),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          active['chemicalRecommendation'].toString(),
                          style: const TextStyle(fontSize: 11.5, color: AppColors.slate600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Button Apply Recommendation
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  final pkg = active['recommendedPackage'].toString();
                  final priceVal = (active['price'] as num).round();
                  final messenger = ScaffoldMessenger.maybeOf(context);
                  Navigator.pop(context);
                  widget.onSelectService?.call(pkg, priceVal);
                  messenger?.showSnackBar(
                    SnackBar(
                      content: Text('Paket rekomendasi dipilih: $pkg'),
                      backgroundColor: const Color(0xFF0F766E),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F766E),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.bolt_rounded, size: 18),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Pesan Paket Rekomendasi AI Ini',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..strokeWidth = 0.5;

    const double step = 25.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

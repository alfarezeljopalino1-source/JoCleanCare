import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../ml/joclean_ml_engine.dart';

class SmartWorkloadEstimatorSheet extends StatefulWidget {
  final Function(int estimatedPrice, int durationMinutes, String summary)? onApplyEstimate;

  const SmartWorkloadEstimatorSheet({
    super.key,
    this.onApplyEstimate,
  });

  @override
  State<SmartWorkloadEstimatorSheet> createState() => _SmartWorkloadEstimatorSheetState();
}

class _SmartWorkloadEstimatorSheetState extends State<SmartWorkloadEstimatorSheet> {
  double _roomArea = 18.0; // in square meters (m2)
  int _propertyTypeIndex = 0; // 0: Kamar Kos, 1: Kos VIP / Studio, 2: Rumah 1 Lantai, 3: Rumah 2 Lantai
  int _stainLevelIndex = 1; // 0: Ringan, 1: Sedang, 2: Berat (Kerak Membandel)
  int _furnishingIndex = 1; // 0: Kosong, 1: Standar, 2: Padat Furnitur
  bool _includeBathroom = true;

  final List<String> _propertyTypes = [
    'Kamar Kos',
    'Studio / VIP',
    'Rumah 1 Lantai',
    'Rumah 2 Lantai',
  ];

  final List<String> _stainLabels = [
    'Ringan (Debu tipis)',
    'Sedang (Kotor normal)',
    'Berat (Kerak porselen & minyak)',
  ];

  final List<String> _furnishingLabels = [
    'Kosong',
    'Standar',
    'Padat Furnitur',
  ];

  // Model Machine Learning: Multiple Linear Regression (OLS Normal Equation)
  DurationPredictionResult get _mlPrediction => JoCleanMlEngine.instance.predictDuration(
        areaM2: _roomArea,
        propertyTypeIndex: _propertyTypeIndex,
        stainLevelIndex: _stainLevelIndex,
        furnishingIndex: _furnishingIndex,
        includeBathroom: _includeBathroom,
      );

  int get _calculatedDurationMinutes => _mlPrediction.predictedMinutes;

  int get _calculatedPrice {
    // Base fee: Rp 30.000
    int base = 30000;
    // Area rate: Rp 1.500 / m2
    int areaCost = (_roomArea * 1500).round();
    // Stain fee
    int stainAdd = _stainLevelIndex == 0
        ? 0
        : (_stainLevelIndex == 1 ? 15000 : 35000);
    // Bathroom fee
    int bathroomCost = _includeBathroom ? 20000 : 0;
    // Property scale adjustment
    int propertyAdd = _propertyTypeIndex * 10000;

    int total = base + areaCost + stainAdd + bathroomCost + propertyAdd;
    // Round to nearest 5.000
    return ((total / 5000).ceil()) * 5000;
  }

  double get _confidenceScore => double.parse((_mlPrediction.rSquared * 100).toStringAsFixed(1));

  int get _recommendedCleaners {
    return _roomArea > 50 || _calculatedDurationMinutes > 180 ? 2 : 1;
  }

  int get _chemicalUsageMl {
    return ((_roomArea * 4) + (_includeBathroom ? 80 : 20) + (_stainLevelIndex * 40)).round();
  }

  @override
  Widget build(BuildContext context) {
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
                    color: const Color(0xFFCCFBF1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Color(0xFF0F766E),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Kalkulator Beban & Tarif Cerdas',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                        ),
                      ),
                      Text(
                        'Prediksi durasi & harga berbasis Machine Learning & Workload',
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
            const SizedBox(height: 18),

            // 1. Luas Ruangan Slider
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Estimasi Luas Ruangan:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.slate800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDFA),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF99F6E4)),
                  ),
                  child: Text(
                    '${_roomArea.toStringAsFixed(0)} m²',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F766E),
                    ),
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: const Color(0xFF0F766E),
                inactiveTrackColor: AppColors.slate200,
                thumbColor: const Color(0xFF0F766E),
                overlayColor: const Color(0xFF0F766E).withOpacity(0.12),
                trackHeight: 4,
              ),
              child: Slider(
                value: _roomArea,
                min: 8.0,
                max: 100.0,
                divisions: 46,
                onChanged: (val) => setState(() => _roomArea = val),
              ),
            ),
            const SizedBox(height: 8),

            // 2. Kategori Tipe Properti
            const Text(
              'Tipe Unit:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.slate800,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_propertyTypes.length, (index) {
                  final isSelected = _propertyTypeIndex == index;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_propertyTypes[index]),
                      selected: isSelected,
                      selectedColor: const Color(0xFF0F766E),
                      labelStyle: TextStyle(
                        fontSize: 12,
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
                      onSelected: (selected) {
                        if (selected) setState(() => _propertyTypeIndex = index);
                      },
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 14),

            // 2.5 Kepadatan Perabot
            const Text(
              'Kondisi Perabot Ruangan:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.slate800,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_furnishingLabels.length, (index) {
                  final isSelected = _furnishingIndex == index;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_furnishingLabels[index]),
                      selected: isSelected,
                      selectedColor: const Color(0xFF0F766E),
                      labelStyle: TextStyle(
                        fontSize: 12,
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
                      onSelected: (selected) {
                        if (selected) setState(() => _furnishingIndex = index);
                      },
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 14),

            // 3. Tingkat Kekotoran
            const Text(
              'Tingkat Kekotoran:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.slate800,
              ),
            ),
            const SizedBox(height: 8),
            Column(
              children: List.generate(_stainLabels.length, (index) {
                final isSelected = _stainLevelIndex == index;
                return GestureDetector(
                  onTap: () => setState(() => _stainLevelIndex = index),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFF0FDFA) : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? const Color(0xFF0F766E) : AppColors.slate200,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                          size: 18,
                          color: isSelected ? const Color(0xFF0F766E) : AppColors.slate400,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _stainLabels[index],
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                              color: isSelected ? AppColors.slate900 : AppColors.slate700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 10),

            // 4. Termasuk Kamar Mandi Dalam Toggle
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.slate50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.slate200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.bathtub_outlined, size: 20, color: Color(0xFF0F766E)),
                        SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            'Termasuk Kamar Mandi Dalam',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.slate800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _includeBathroom,
                    activeColor: const Color(0xFF0F766E),
                    onChanged: (val) => setState(() => _includeBathroom = val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Card Output Data Science / Prediksi Cerdas
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F766E), Color(0xFF115E59)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F766E).withOpacity(0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Flexible(
                        child: Row(
                          children: [
                            Icon(Icons.insights_rounded, color: Color(0xFF5EEAD4), size: 18),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'ML LINEAR REGRESSION (OLS)',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF5EEAD4),
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'R²: ${_confidenceScore}% • MAE ±${_mlPrediction.maeMinutes.toStringAsFixed(1)}m (${_mlPrediction.trainingSampleCount} data)',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Estimasi Waktu Kerja',
                              style: TextStyle(fontSize: 12, color: Color(0xFFCCFBF1)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${(_calculatedDurationMinutes / 60).floor()} Jam ${_calculatedDurationMinutes % 60} Menit',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'Estimasi Biaya Transparan',
                              style: TextStyle(fontSize: 12, color: Color(0xFFCCFBF1)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Rp ${_calculatedPrice.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white24, height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          '• Alokasi: $_recommendedCleaners Mitra Pro Cleaner',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFFE2E8F0)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '• Estimasi Chemical: ~$_chemicalUsageMl ml',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFFE2E8F0)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Tombol Terapkan
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  final summary = '${_propertyTypes[_propertyTypeIndex]} (${_roomArea.toStringAsFixed(0)} m²)';
                  final estPrice = _calculatedPrice;
                  final estDur = _calculatedDurationMinutes;
                  final messenger = ScaffoldMessenger.maybeOf(context);
                  Navigator.pop(context);
                  widget.onApplyEstimate?.call(estPrice, estDur, summary);
                  messenger?.showSnackBar(
                    SnackBar(
                      content: Text('Estimasi diterapkan: $summary - Rp $estPrice'),
                      backgroundColor: const Color(0xFF0F766E),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F766E),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_outline_rounded, size: 18),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Gunakan Estimasi Ini untuk Pemesanan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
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

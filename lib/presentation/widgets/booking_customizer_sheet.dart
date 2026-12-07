import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/customer_models.dart';
import '../../data/mock_data.dart';

class BookingCustomizerSheet extends StatefulWidget {
  final CleaningServiceItem service;
  final Function(CustomizerUnitOption unit, List<CustomizerAddonOption> addons, int total) onProceed;
  final Function(CustomizerUnitOption unit, List<CustomizerAddonOption> addons, int total) onAddToCart;

  const BookingCustomizerSheet({
    super.key,
    required this.service,
    required this.onProceed,
    required this.onAddToCart,
  });

  @override
  State<BookingCustomizerSheet> createState() => _BookingCustomizerSheetState();
}

class _BookingCustomizerSheetState extends State<BookingCustomizerSheet> {
  late Map<String, dynamic> _customizerConfig;
  late List<CustomizerUnitOption> _units;
  late List<CustomizerAddonOption> _addons;
  late CustomizerUnitOption _selectedUnit;
  final Set<String> _selectedAddonIds = {};

  @override
  void initState() {
    super.initState();
    _customizerConfig = MockData.getServiceCustomizerData(widget.service.id);
    final rawUnits = _customizerConfig['units'] as List<CustomizerUnitOption>;
    const presetIds = {'cat_kos', 'cat_rumah', 'cat_deep', 'cat_pindahan', 'cat_ac', 'cat_setrika', 'cat_kasur'};
    if (presetIds.contains(widget.service.id)) {
      _units = rawUnits;
    } else {
      _units = [
        CustomizerUnitOption(
          id: '${widget.service.id}_std',
          label: 'Paket Standar ${widget.service.title}',
          description: widget.service.shortDesc,
          price: widget.service.basePrice,
        ),
        CustomizerUnitOption(
          id: '${widget.service.id}_plus',
          label: 'Paket Ekstra ${widget.service.title}',
          description: 'Durasi & cakupan lebih luas (${widget.service.durationLabel})',
          price: (widget.service.basePrice * 1.4).round(),
        ),
      ];
    }
    _addons = _customizerConfig['addons'] as List<CustomizerAddonOption>;
    _selectedUnit = _units.first;
  }

  int get _calculatedTotal {
    int total = _selectedUnit.price;
    for (final addon in _addons) {
      if (_selectedAddonIds.contains(addon.id)) {
        total += addon.price;
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final String headerTitle = _customizerConfig['headerTitle'] as String? ?? widget.service.title;
    final String sectionTitle = _customizerConfig['sectionUnitTitle'] as String? ?? 'PILIHAN SPESIFIKASI';

    return Material(
      color: AppColors.white,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.slate200,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(headerTitle, style: AppTypography.headline),
                      const SizedBox(height: 2),
                      Text(
                        'Pilih spesifikasi yang sesuai untuk estimasi akurat',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.slate500),
                ),
              ],
            ),
          ),
          const Divider(height: 20, color: AppColors.borderSubtle),

          // Body Form
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Unit Selection Section
                  Text(sectionTitle, style: AppTypography.overline),
                  const SizedBox(height: 10),
                  ..._units.map((unit) {
                    final isSelected = _selectedUnit.id == unit.id;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedUnit = unit),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF0F766E).withValues(alpha: 0.08)
                              : AppColors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? const Color(0xFF0F766E) : AppColors.borderSubtle,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                              color: isSelected ? const Color(0xFF0F766E) : AppColors.slate400,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(unit.label, style: AppTypography.bodyMedium),
                                  const SizedBox(height: 2),
                                  Text(unit.description, style: AppTypography.caption),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Rp ${(unit.price / 1000).toStringAsFixed(0)}rb',
                              style: AppTypography.monoNumber.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0F766E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 18),

                  // Addons Section (Khusus per layanan)
                  const Text('LAYANAN TAMBAHAN (OPSIONAL)', style: AppTypography.overline),
                  const SizedBox(height: 10),
                  ..._addons.map((addon) {
                    final isChecked = _selectedAddonIds.contains(addon.id);
                    return CheckboxListTile(
                      value: isChecked,
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedAddonIds.add(addon.id);
                          } else {
                            _selectedAddonIds.remove(addon.id);
                          }
                        });
                      },
                      contentPadding: EdgeInsets.zero,
                      activeColor: const Color(0xFF0F766E),
                      title: Text(addon.name, style: AppTypography.bodyMedium),
                      subtitle: Text(addon.desc, style: AppTypography.caption),
                      secondary: Text(
                        '+Rp ${(addon.price / 1000).toStringAsFixed(0)}rb',
                        style: AppTypography.caption.copyWith(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F766E),
                        ),
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                    );
                  }),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),

          const Divider(height: 1, color: AppColors.borderSubtle),

          // Bottom Bar Estimasi & Lanjut
          // Bottom Bar Estimasi, + Keranjang, & Langsung Pesan
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('TOTAL ESTIMASI', style: AppTypography.overline),
                    Text(
                      'Rp ${_formatRupiah(_calculatedTotal)}',
                      style: AppTypography.headline.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: const Color(0xFF0F766E),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    // Tombol Tambah ke Keranjang
                    Expanded(
                      flex: 4,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F766E),
                          side: const BorderSide(color: Color(0xFF0F766E), width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () {
                          final selectedAddonList = _addons
                              .where((a) => _selectedAddonIds.contains(a.id))
                              .toList();
                          widget.onAddToCart(_selectedUnit, selectedAddonList, _calculatedTotal);
                        },
                        icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                        label: const Text(
                          '+ Keranjang',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Tombol Langsung Pesan (Sesuai arahan Jopal)
                    Expanded(
                      flex: 5,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F766E),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () {
                          final selectedAddonList = _addons
                              .where((a) => _selectedAddonIds.contains(a.id))
                              .toList();
                          widget.onProceed(_selectedUnit, selectedAddonList, _calculatedTotal);
                        },
                        icon: const Icon(Icons.flash_on_rounded, size: 18),
                        label: const Text(
                          'Langsung Pesan',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  String _formatRupiah(int amount) {
    return amount.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }
}

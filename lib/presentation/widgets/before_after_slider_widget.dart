import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class BeforeAfterSliderWidget extends StatefulWidget {
  final String title;
  final String location;
  final String cleanerName;
  final VoidCallback? onShareGlowUp;

  const BeforeAfterSliderWidget({
    super.key,
    this.title = 'Transformasi Kamar Mandi Kosan',
    this.location = 'Pogung Baru UGM, Sleman',
    this.cleanerName = 'Rian Prasetyo',
    this.onShareGlowUp,
  });

  @override
  State<BeforeAfterSliderWidget> createState() => _BeforeAfterSliderWidgetState();
}

class _BeforeAfterSliderWidgetState extends State<BeforeAfterSliderWidget> {
  double _splitFraction = 0.50; // 0.0 to 1.0

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.slate200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Widget
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCCFBF1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.compare_rounded,
                      color: Color(0xFF0F766E),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                        ),
                      ),
                      Text(
                        '${widget.location} • Mitra: ${widget.cleanerName}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.slate500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'TERVERIFIKASI',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF16A34A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Interactive Comparison Canvas
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final height = 190.0;
              final splitX = width * _splitFraction;

              return GestureDetector(
                onHorizontalDragUpdate: (details) {
                  setState(() {
                    _splitFraction = (details.localPosition.dx / width).clamp(0.05, 0.95);
                  });
                },
                child: Stack(
                  children: [
                    // Base: AFTER State (Clean, Shiny, Teal/Cyan tint)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: width,
                        height: height,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              top: 20,
                              right: 20,
                              child: Icon(
                                Icons.auto_awesome,
                                size: 50,
                                color: Colors.white.withOpacity(0.2),
                              ),
                            ),
                            Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 36),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'KINCLONG & HIGIENIS',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                  Text(
                                    'Bebas Kerak • 99.9% Bakteri Hilang',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.85),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Tag Sesudah
                            Positioned(
                              top: 10,
                              right: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.55),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'SESUDAH ✨',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Overlay: BEFORE State (Dirty, Amber/Slate tint, clipped)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: ClipRect(
                        clipper: _HorizontalSplitClipper(splitX),
                        child: Container(
                          width: width,
                          height: height,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF78350F), Color(0xFF451A03)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Stack(
                            children: [
                              Positioned(
                                top: 20,
                                left: 20,
                                child: Icon(
                                  Icons.warning_amber_rounded,
                                  size: 50,
                                  color: Colors.white.withOpacity(0.15),
                                ),
                              ),
                              Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.grain_rounded, color: Color(0xFFFDE68A), size: 36),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'KONDISI AWAL',
                                      style: TextStyle(
                                        color: Color(0xFFFDE68A),
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                    const Text(
                                      'Kerak Menguning & Noda Menahun',
                                      style: TextStyle(
                                        color: Color(0xFFFEF3C7),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Tag Sebelum
                              Positioned(
                                top: 10,
                                left: 10,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.55),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'SEBELUM ⚠️',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Vertical Divider Line & Draggable Handle Knob
                    Positioned(
                      left: splitX - 1.5,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: 3,
                        color: Colors.white,
                      ),
                    ),
                    Positioned(
                      left: splitX - 18,
                      top: (height / 2) - 18,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.swap_horiz_rounded,
                          color: Color(0xFF0F766E),
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 8),

          // Caption Hint
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '👈 Geser pembatas untuk lihat perbandingan',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.slate500,
                  fontStyle: FontStyle.italic,
                ),
              ),
              Text(
                '${(_splitFraction * 100).toInt()}% Sebelum',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.slate700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Share Glow Up CTA
          SizedBox(
            width: double.infinity,
            height: 42,
            child: OutlinedButton.icon(
              onPressed: () {
                widget.onShareGlowUp?.call();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Story Glow-Up siap dibagikan ke Instagram / WhatsApp!'),
                    backgroundColor: Color(0xFF0F766E),
                  ),
                );
              },
              icon: const Icon(Icons.share_rounded, size: 16),
              label: const Text(
                'Bagikan Glow-Up Kosan ke Medsos',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF0F766E),
                side: const BorderSide(color: Color(0xFF0F766E)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HorizontalSplitClipper extends CustomClipper<Rect> {
  final double splitX;
  _HorizontalSplitClipper(this.splitX);

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(0, 0, splitX, size.height);
  }

  @override
  bool shouldReclip(_HorizontalSplitClipper oldClipper) {
    return oldClipper.splitX != splitX;
  }
}

import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class VoiceBookingSheet extends StatefulWidget {
  final Function(String address, String service, String time, int price)? onBookingExtracted;

  const VoiceBookingSheet({super.key, this.onBookingExtracted});

  @override
  State<VoiceBookingSheet> createState() => _VoiceBookingSheetState();
}

class _VoiceBookingSheetState extends State<VoiceBookingSheet> with SingleTickerProviderStateMixin {
  bool _isListening = false;
  bool _isExtracted = false;

  late AnimationController _pulseAnimCtrl;

  String _transcription = 'Tekan tombol mikrofon di bawah dan sebutkan kebutuhan bebersih lu secara santai...';

  final Map<String, dynamic> _parsedData = {
    'address': 'Kosan Pogung Baru Blok F No. 8, Sleman',
    'service': 'Deep Clean Kamar Mandi & Sapu/Pel Lantai',
    'time': 'Hari ini, 14:00 WIB',
    'estimatedPrice': 65000,
    'estimatedDuration': '1 Jam 30 Menit',
  };

  @override
  void initState() {
    super.initState();
    _pulseAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseAnimCtrl.dispose();
    super.dispose();
  }

  void _toggleListening() async {
    if (_isListening) {
      setState(() {
        _isListening = false;
      });
      return;
    }

    setState(() {
      _isListening = true;
      _isExtracted = false;
      _transcription = 'Mendengarkan suara lu... ("Bro tolong bersihin kamar kos Pogung Baru Blok F no 8, kamar mandi sama lantai jam 2 siang")';
    });

    // Simulate speech-to-text and AI extraction
    await Future.delayed(const Duration(milliseconds: 2200));

    if (mounted) {
      setState(() {
        _isListening = false;
        _isExtracted = true;
        _transcription = '"Bro tolong bersihin kamar kos Pogung Baru Blok F no 8, kamar mandi berkerak sama pel lantai ya jam 2 siang ini."';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.slate200,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3E8FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.mic_rounded,
                        color: Color(0xFF9333EA),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Voice Booking AI',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.slate900,
                          ),
                        ),
                        Text(
                          'Pesan bebersih instan cukup dengan bicara',
                          style: TextStyle(fontSize: 11, color: AppColors.slate500),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: AppColors.slate400),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Big Animated Mic Button
            GestureDetector(
              onTap: _toggleListening,
              child: AnimatedBuilder(
                animation: _pulseAnimCtrl,
                builder: (context, child) {
                  return Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: _isListening
                            ? [const Color(0xFFEF4444), const Color(0xFFDC2626)]
                            : [const Color(0xFF0F766E), const Color(0xFF0D9488)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (_isListening ? const Color(0xFFEF4444) : const Color(0xFF0F766E))
                              .withOpacity(_isListening ? (0.3 + (_pulseAnimCtrl.value * 0.3)) : 0.25),
                          blurRadius: _isListening ? 20 : 12,
                          spreadRadius: _isListening ? 4 : 1,
                        ),
                      ],
                    ),
                    child: Icon(
                      _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                      color: Colors.white,
                      size: 38,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _isListening ? 'Sedang merekam suara... Tekan lagi untuk selesai' : 'Tekan untuk Mulai Bicara',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _isListening ? const Color(0xFFDC2626) : AppColors.slate700,
              ),
            ),
            const SizedBox(height: 16),

            // Transcription speech bubble
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.slate50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.slate200),
              ),
              child: Text(
                _transcription,
                style: TextStyle(
                  fontSize: 12.5,
                  fontStyle: _isExtracted ? FontStyle.normal : FontStyle.italic,
                  color: _isExtracted ? AppColors.slate900 : AppColors.slate500,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),

            // AI NLP Extraction Box
            if (_isExtracted) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDFA),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF99F6E4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.auto_awesome, color: Color(0xFF0F766E), size: 16),
                        SizedBox(width: 6),
                        Text(
                          'HASIL EKSTRAKSI OTOMATIS NLP:',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F766E),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _buildExtractedRow(Icons.location_on_outlined, 'Alamat', _parsedData['address']),
                    const SizedBox(height: 6),
                    _buildExtractedRow(Icons.cleaning_services_outlined, 'Layanan', _parsedData['service']),
                    const SizedBox(height: 6),
                    _buildExtractedRow(Icons.access_time_rounded, 'Jadwal', _parsedData['time']),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Estimasi Durasi: ${_parsedData['estimatedDuration']}',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.slate600),
                        ),
                        Text(
                          'Rp ${(_parsedData['estimatedPrice'] as int).toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Confirm Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    widget.onBookingExtracted?.call(
                      _parsedData['address'],
                      _parsedData['service'],
                      _parsedData['time'],
                      _parsedData['estimatedPrice'] as int,
                    );
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Pesanan dari Voice Booking berhasil dibuat!'),
                        backgroundColor: Color(0xFF0F766E),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Konfirmasi Pesanan Cepat',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildExtractedRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF0F766E)),
        const SizedBox(width: 8),
        Text('$label: ', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.slate700)),
        Expanded(
          child: Text(value, style: const TextStyle(fontSize: 12, color: AppColors.slate900)),
        ),
      ],
    );
  }
}

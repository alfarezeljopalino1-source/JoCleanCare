import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../services/ai_service.dart';

class VoiceBookingSheet extends StatefulWidget {
  final Function(String address, String service, String time, int price)? onBookingExtracted;

  const VoiceBookingSheet({super.key, this.onBookingExtracted});

  @override
  State<VoiceBookingSheet> createState() => _VoiceBookingSheetState();
}

class _VoiceBookingSheetState extends State<VoiceBookingSheet> with SingleTickerProviderStateMixin {
  bool _isListening = false;
  bool _isExtracted = false;
  String? _aiProviderLabel;
  String? _aiErrorMsg;
  final TextEditingController _promptController = TextEditingController(
    text: 'Tolong bersihin kamar kos Pogung Baru Blok F no 8, kamar mandi berkerak sama pel lantai jam 2 siang ini',
  );

  late AnimationController _pulseAnimCtrl;

  String _transcription = 'Ketik atau rekam kebutuhan bebersih lu di bawah, AI API akan mengekstrak jadwal & layanan otomatis.';

  Map<String, dynamic> _parsedData = {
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
    _promptController.dispose();
    _pulseAnimCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_isListening) return;
    final input = _promptController.text.trim();
    if (input.isEmpty) {
      setState(() => _aiErrorMsg = 'Ketik kalimat permintaan pembersihan terlebih dahulu.');
      return;
    }

    setState(() {
      _isListening = true;
      _isExtracted = false;
      _aiErrorMsg = null;
      _transcription = 'Memproses permintaan melalui AI API: "$input"';
    });

    final res = await AiService().extractBookingFromText(transcript: input);
    if (!mounted) return;

    setState(() {
      _isListening = false;
      if (res.ok && res.data.isNotEmpty) {
        final d = res.data;
        _parsedData = {
          'address': (d['address'] ?? 'Sleman, DI Yogyakarta').toString(),
          'service': (d['service'] ?? 'Pembersihan Kamar Kos').toString(),
          'time': (d['time'] ?? 'Hari ini, 14:00 WIB').toString(),
          'estimatedPrice': (d['estimatedPrice'] is num) ? (d['estimatedPrice'] as num).round() : 65000,
          'estimatedDuration': (d['estimatedDuration'] ?? '1 Jam 30 Menit').toString(),
        };
        _aiProviderLabel = res.provider ?? 'AI API';
        _isExtracted = true;
        _transcription = '"$input"';
      } else {
        _aiErrorMsg = res.error ?? 'AI API belum aktif.';
        _isExtracted = false;
      }
    });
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
                Expanded(
                  child: Row(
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
                      const Expanded(
                        child: Column(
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
            TextField(
              controller: _promptController,
              maxLines: 2,
              style: const TextStyle(fontSize: 12.5),
              decoration: InputDecoration(
                labelText: 'Teks / Transkrip Permintaan Order',
                hintText: 'Contoh: besok bersih kos di Jakal KM 6 jam 10 pagi',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _isListening ? 'Menghubungi AI Booking Extractor...' : 'Tekan tombol di atas untuk Ekstrak lewat AI API',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _isListening ? const Color(0xFFDC2626) : AppColors.slate700,
              ),
            ),
            if (_aiErrorMsg != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Text(_aiErrorMsg!, style: const TextStyle(fontSize: 11.5, color: Color(0xFFB91C1C))),
              ),
            ],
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
                    Row(
                      children: [
                        const Icon(Icons.auto_awesome, color: Color(0xFF0F766E), size: 16),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _aiProviderLabel != null
                                ? 'HASIL EKSTRAKSI AI ($_aiProviderLabel):'
                                : 'HASIL EKSTRAKSI OTOMATIS NLP:',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F766E),
                              letterSpacing: 0.5,
                            ),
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
                        Expanded(
                          child: Text(
                            'Estimasi Durasi: ${_parsedData['estimatedDuration']}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: AppColors.slate600),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Rp ${(_parsedData['estimatedPrice'] as num).round().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}',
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
                    final addr = _parsedData['address'].toString();
                    final srv = _parsedData['service'].toString();
                    final tm = _parsedData['time'].toString();
                    final prc = (_parsedData['estimatedPrice'] as num).round();
                    final messenger = ScaffoldMessenger.maybeOf(context);
                    Navigator.pop(context);
                    widget.onBookingExtracted?.call(addr, srv, tm, prc);
                    messenger?.showSnackBar(
                      const SnackBar(
                        content: Text('Pesanan dari Voice Booking siap dikonfirmasi!'),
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

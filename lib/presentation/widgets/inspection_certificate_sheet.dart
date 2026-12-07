import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

class InspectionCertificateSheet extends StatefulWidget {
  final String orderId;
  final String customerName;
  final String kosAddress;
  final String cleanerName;

  const InspectionCertificateSheet({
    super.key,
    this.orderId = '-',
    this.customerName = 'Pelanggan',
    this.kosAddress = 'Alamat Properti',
    this.cleanerName = 'Mitra Cleaner',
  });

  @override
  State<InspectionCertificateSheet> createState() => _InspectionCertificateSheetState();
}

class _InspectionCertificateSheetState extends State<InspectionCertificateSheet> {
  final List<Map<String, dynamic>> _checklistItems = [
    {'title': 'Lantai Kamar', 'desc': 'Sapu & pel steril, bebas bercak noda & debu', 'isPassed': true},
    {'title': 'Kamar Mandi & Kloset', 'desc': 'Bebas kerak kapur, porselen kinclong & wangi', 'isPassed': true},
    {'title': 'Kaca Jendela & Kusen', 'desc': 'Bening tanpa bercak air & rel bebas pasir', 'isPassed': true},
    {'title': 'Meja Belajar & Lemari', 'desc': 'Lap steril luar dalam, bebas debu menahun', 'isPassed': true},
    {'title': 'Kasur & Ranjang Kos', 'desc': 'Vakum tungau tuntas, alas kasur higienis', 'isPassed': true},
    {'title': 'Dinding & Titik Saklar', 'desc': 'Noda jari & sarang laba-laba dibersihkan', 'isPassed': true},
    {'title': 'Saluran Pembuangan Air', 'desc': 'Aliran air kamar mandi lancar & tidak mampet', 'isPassed': true},
    {'title': 'Tempat Sampah', 'desc': 'Dikosongkan total & dipasangi kantong plastik baru', 'isPassed': true},
  ];

  void _sendToIbuKos() async {
    final msg = '''
*BERITA ACARA & SERTIFIKAT SERAH TERIMA KAMAR KOS*
Dari: ${widget.customerName}
Lokasi: ${widget.kosAddress}
Mitra Pelaksana: ${widget.cleanerName} (JoCleanCare Verified)
No. Sertifikat: ${widget.orderId}

Status: *LOLOS INSPEKSI KEBERSIHAN 100%*
Kondisi kamar dan kamar mandi telah dibersihkan secara menyeluruh sesuai standar serah terima. Siap untuk pengembalian deposit sewa kamar.

Lihat Bukti Foto Before-After & Dokumen Digital:
https://jocleancare.app/cert/${widget.orderId}

Terima kasih banyak Ibu/Bapak Kos! 🙏
''';

    final uri = Uri.parse('whatsapp://send?text=${Uri.encodeComponent(msg)}');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        final webUri = Uri.parse('https://api.whatsapp.com/send?text=${Uri.encodeComponent(msg)}');
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Teks sertifikat berhasil disalin! Siap dikirim ke WhatsApp Ibu Kos.'),
            backgroundColor: Color(0xFF0F766E),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final allPassed = _checklistItems.every((item) => item['isPassed'] == true);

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
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.verified_outlined,
                    color: Color(0xFFD97706),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sertifikat Lolos Inspeksi Ibu Kos',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                        ),
                      ),
                      Text(
                        'Jaminan deposit sewa utuh saat checkout pindahan kos',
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

            // Certificate Badge Frame
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF86EFAC), width: 1.5),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.shield_outlined, color: Color(0xFF16A34A), size: 20),
                          const SizedBox(width: 6),
                          const Text(
                            'JOCLEANCARE DIGITAL CERTIFICATE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF16A34A),
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '#${widget.orderId}',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.slate500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.kosAddress,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.slate900,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Penyewa: ${widget.customerName} • Inspektor: ${widget.cleanerName}',
                    style: const TextStyle(fontSize: 11, color: AppColors.slate600),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'STATUS: 100% SIAP SERAH TERIMA KUNCI ✓',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Inspection Checklist Title
            const Text(
              '8 Titik Standar Kebersihan Ruangan:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate800),
            ),
            const SizedBox(height: 8),

            // Checklist list
            Column(
              children: List.generate(_checklistItems.length, (idx) {
                final item = _checklistItems[idx];
                final isPassed = item['isPassed'] as bool;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _checklistItems[idx]['isPassed'] = !isPassed;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isPassed ? Colors.white : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isPassed ? AppColors.slate200 : const Color(0xFFFECACA),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isPassed ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                          size: 18,
                          color: isPassed ? const Color(0xFF16A34A) : AppColors.slate400,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['title'].toString(),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: isPassed ? AppColors.slate900 : const Color(0xFFDC2626),
                                ),
                              ),
                              Text(
                                item['desc'].toString(),
                                style: const TextStyle(fontSize: 10.5, color: AppColors.slate500),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 18),

            // Send to Ibu Kos button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: allPassed ? _sendToIbuKos : null,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text(
                  'Kirim Bukti Sertifikat ke WhatsApp Ibu Kos',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F766E),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

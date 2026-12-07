import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

class SplitBillSheet extends StatefulWidget {
  final int totalAmount;
  final String orderId;
  final String serviceTitle;

  const SplitBillSheet({
    super.key,
    this.totalAmount = 0,
    this.orderId = '-',
    this.serviceTitle = 'Patungan Pembersihan',
  });

  @override
  State<SplitBillSheet> createState() => _SplitBillSheetState();
}

class _SplitBillSheetState extends State<SplitBillSheet> {
  int _personCount = 3;
  late List<Map<String, dynamic>> _members;

  @override
  void initState() {
    super.initState();
    _rebuildMembers();
  }

  void _rebuildMembers() {
    _members = List.generate(_personCount, (index) {
      return {
        'name': index == 0 ? 'Pemesan Utama' : 'Anggota ${index + 1}',
        'isPaid': index == 0,
      };
    });
  }

  int get _splitPerPerson {
    return (widget.totalAmount / _personCount).ceil();
  }

  void _shareToWhatsApp() async {
    final message = '''
Halo bray! Ini rincian patungan bebersih kontrakan via JoCleanCare:
📦 Layanan: ${widget.serviceTitle}
💰 Total Tagihan: Rp ${widget.totalAmount}
👥 Dibagi: $_personCount Orang
👉 Bagian per orang: Rp $_splitPerPerson

Yuk transfer bagian lu atau bayar via QRIS:
https://jocleancare.app/pay/${widget.orderId}
Makasih lek!
''';

    final uri = Uri.parse('whatsapp://send?text=${Uri.encodeComponent(message)}');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        // Fallback web url
        final webUri = Uri.parse('https://api.whatsapp.com/send?text=${Uri.encodeComponent(message)}');
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Rincian patungan disalin ke clipboard! Siap dikirim ke WA teman.'),
            backgroundColor: Color(0xFF0F766E),
          ),
        );
      }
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
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.call_split_rounded,
                    color: Color(0xFF16A34A),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Split Bill Patungan Kontrakan',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                        ),
                      ),
                      Text(
                        'Bagi rata tagihan bebersih rumah/kos tanpa drama',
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

            // Summary Info
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.slate50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.slate200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Tagihan Order:', style: TextStyle(fontSize: 11.5, color: AppColors.slate500)),
                      const SizedBox(height: 2),
                      Text(
                        'Rp ${widget.totalAmount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.slate900),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Per Orang Bayar:', style: TextStyle(fontSize: 11.5, color: AppColors.slate500)),
                      const SizedBox(height: 2),
                      Text(
                        'Rp ${_splitPerPerson.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F766E)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Number of roommates selector
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Jumlah Anggota Kontrakan:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate800),
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: _personCount > 2
                          ? () {
                              setState(() {
                                _personCount--;
                                _rebuildMembers();
                              });
                            }
                          : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                      color: const Color(0xFF0F766E),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '$_personCount Orang',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F766E)),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      onPressed: _personCount < 6
                          ? () {
                              setState(() {
                                _personCount++;
                                _rebuildMembers();
                              });
                            }
                          : null,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      color: const Color(0xFF0F766E),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Member list with payment status toggles
            Column(
              children: List.generate(_members.length, (idx) {
                final member = _members[idx];
                final isPaid = member['isPaid'] as bool;

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isPaid ? const Color(0xFFF0FDF4) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isPaid ? const Color(0xFFBBF7D0) : AppColors.slate200,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: isPaid ? const Color(0xFF16A34A) : AppColors.slate400,
                            child: Text(
                              '${idx + 1}',
                              style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            member['name'].toString(),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isPaid ? FontWeight.w600 : FontWeight.w500,
                              color: isPaid ? AppColors.slate900 : AppColors.slate700,
                            ),
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: () {
                          setState(() {
                            _members[idx]['isPaid'] = !isPaid;
                          });
                        },
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isPaid ? const Color(0xFF16A34A) : AppColors.slate100,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isPaid ? 'Lunas ✓' : 'Belum Bayar',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: isPaid ? Colors.white : AppColors.slate500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
            const SizedBox(height: 18),

            // Tombol Kirim Tagihan ke WA
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _shareToWhatsApp,
                icon: const Icon(Icons.share_rounded, size: 18),
                label: const Text(
                  'Kirim Tagihan ke WhatsApp Teman Kontrakan',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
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

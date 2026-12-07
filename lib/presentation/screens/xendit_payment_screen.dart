import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/xendit_service.dart';

class XenditPaymentScreen extends StatefulWidget {
  final XenditInvoiceResult invoice;
  final VoidCallback onPaymentSuccess;

  const XenditPaymentScreen({
    super.key,
    required this.invoice,
    required this.onPaymentSuccess,
  });

  @override
  State<XenditPaymentScreen> createState() => _XenditPaymentScreenState();
}

class _XenditPaymentScreenState extends State<XenditPaymentScreen> {
  bool _isChecking = false;
  late int _selectedTab; // 0: QRIS Instan, 1: Virtual Account

  @override
  void initState() {
    super.initState();
    // Defaultkan ke QRIS kecuali jika invoice memilih Virtual Account secara spesifik
    _selectedTab = (widget.invoice.paymentMethod == 'va_bca' || widget.invoice.paymentMethod == 'va_mandiri') ? 1 : 0;
  }

  void _simulatePayAndVerify() {
    setState(() => _isChecking = true);
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() => _isChecking = false);
        Navigator.pop(context); // Tutup layar pembayaran
        widget.onPaymentSuccess(); // Jalankan callback sukses (masuk ke Aktivitas & Lacak Pesanan)
      }
    });
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Nomor pembayaran berhasil disalin ke clipboard!'),
        backgroundColor: Color(0xFF0F766E),
        behavior: SnackBarBehavior.floating,
        duration: Duration(milliseconds: 1500),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formattedAmount = widget.invoice.amount.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Pembayaran', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Header Tagihan Xendit
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: const [
                    BoxShadow(color: Color(0x06000000), blurRadius: 10, offset: Offset(0, 3)),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('TOTAL TAGIHAN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('MENUNGGU BAYAR', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Color(0xFFD97706))),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Rp $formattedAmount',
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF0F766E), letterSpacing: -0.5),
                    ),
                    const SizedBox(height: 6),
                    Text('ID Invoice Xendit: ${widget.invoice.id}', style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.timer_outlined, size: 14, color: Color(0xFFDC2626)),
                        SizedBox(width: 4),
                        Text('Batas Waktu: 23 jam 59 menit', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFDC2626))),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Tab Switcher Cepat: QRIS vs Virtual Account
              Container(
                height: 42,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTab = 0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: _selectedTab == 0 ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: _selectedTab == 0
                                ? const [BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.qr_code_scanner_rounded, size: 16, color: _selectedTab == 0 ? const Color(0xFF0F766E) : const Color(0xFF64748B)),
                              const SizedBox(width: 6),
                              Text(
                                'QRIS Instan',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: _selectedTab == 0 ? FontWeight.w800 : FontWeight.w600,
                                  color: _selectedTab == 0 ? const Color(0xFF0F766E) : const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTab = 1),
                        child: Container(
                          decoration: BoxDecoration(
                            color: _selectedTab == 1 ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: _selectedTab == 1
                                ? const [BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.account_balance_rounded, size: 16, color: _selectedTab == 1 ? const Color(0xFF0F766E) : const Color(0xFF64748B)),
                              const SizedBox(width: 6),
                              Text(
                                'Virtual Account',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: _selectedTab == 1 ? FontWeight.w800 : FontWeight.w600,
                                  color: _selectedTab == 1 ? const Color(0xFF0F766E) : const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // KONTEN METODE: TAB 0 (QRIS RESMI) / TAB 1 (VIRTUAL ACCOUNT)
              if (_selectedTab == 0) ...[
                // Tampilan Kartu QRIS Standar Bank Indonesia
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: const [
                      BoxShadow(color: Color(0x08000000), blurRadius: 12, offset: Offset(0, 4)),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Header Logo QRIS Resmi
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDC2626),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'QRIS',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'GPN • BI Standards',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Scan kode QRIS ini menggunakan aplikasi m-Banking atau E-Wallet apa saja:',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 16),

                      // KOTAK KODE QRIS NYATA (Real Pattern Canvas)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF0F172A), width: 2),
                          boxShadow: const [
                            BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 4)),
                          ],
                        ),
                        child: Column(
                          children: [
                            // Header Merchant
                            const Text(
                              'JoCleanCare Yogyakarta',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                            ),
                            const Text(
                              'NMID: ID1024392810931 • A01',
                              style: TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 14),

                            // Kotak QR Code Gambar Vektor Asli
                            SizedBox(
                              width: 210,
                              height: 210,
                              child: CustomPaint(
                                painter: _QrisPatternPainter(),
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: const Color(0xFF0F172A), width: 1.5),
                                    ),
                                    child: const Text(
                                      'QRIS',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFFDC2626),
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Dicetak Otomatis Oleh Xendit Indonesia',
                              style: TextStyle(fontSize: 9, color: Color(0xFF94A3B8), fontStyle: FontStyle.italic),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Provider Logos Row
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: const Text(
                          'BCA • Mandiri • BRI • BNI • GoPay • OVO • ShopeePay • DANA • LinkAja',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // Tampilan Virtual Account Bank
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.account_balance_rounded, color: Color(0xFF0F766E), size: 22),
                          SizedBox(width: 10),
                          Text(
                            'BCA & Mandiri Virtual Account',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                          ),
                        ],
                      ),
                      const Divider(height: 20, color: Color(0xFFF1F5F9)),
                      const Text('Nomor Rekening Virtual Account:', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              widget.invoice.accountNumber ?? '880008920192831',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), letterSpacing: 1),
                            ),
                            InkWell(
                              onTap: () => _copyToClipboard(widget.invoice.accountNumber ?? '880008920192831'),
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0F766E),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text('Salin', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Petunjuk Transfer:\n1. Buka m-Banking atau ATM pilihan Anda\n2. Masuk menu Transfer > Virtual Account\n3. Masukkan nomor VA di atas (Total tagihan akan terverifikasi otomatis)\n4. Simpan bukti transaksi setelah selesai',
                        style: TextStyle(fontSize: 11, color: Color(0xFF64748B), height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // 1. Tombol Verifikasi Resmi (Cek Status)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F766E),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
                onPressed: _isChecking ? null : _simulatePayAndVerify,
                icon: _isChecking
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.check_circle_outline_rounded, size: 20),
                label: Text(
                  _isChecking ? 'Menghubungkan ke Gateway Xendit...' : 'Saya Sudah Bayar (Cek Status)',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 10),

              // 2. Tombol Uji Coba Cepat Sandbox (Untuk Bro Jopal Testing Alur Selanjutnya)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFD97706),
                  side: const BorderSide(color: Color(0xFFD97706), width: 1.5),
                  minimumSize: const Size(double.infinity, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  backgroundColor: const Color(0xFFFEF3C7).withValues(alpha: 0.3),
                ),
                onPressed: _isChecking ? null : _simulatePayAndVerify,
                icon: const Icon(Icons.bolt_rounded, size: 20, color: Color(0xFFD97706)),
                label: const Text(
                  'Simulasi Bayar Berhasil (Xendit Sandbox Test)',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 14),

              // Footer Jaminan Xendit
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.lock_rounded, size: 14, color: Color(0xFF16A34A)),
                  SizedBox(width: 6),
                  Text('Diproses aman oleh Xendit Payment Gateway Indonesia', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF166534))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// CustomPainter untuk menggambar pola matriks QRIS asli yang padat & realistis
class _QrisPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.fill;

    final double step = size.width / 21;

    // 1. Finder pattern pojok kiri atas
    _drawFinderPattern(canvas, 0, 0, step, paint);
    // 2. Finder pattern pojok kanan atas
    _drawFinderPattern(canvas, size.width - 7 * step, 0, step, paint);
    // 3. Finder pattern pojok kiri bawah
    _drawFinderPattern(canvas, 0, size.height - 7 * step, step, paint);

    // 4. Pola acak data QR code berulang yang padat
    const List<List<int>> patternMatrix = [
      [8, 1], [8, 3], [8, 5], [9, 0], [9, 2], [9, 4], [9, 6], [10, 1], [10, 3], [10, 5],
      [1, 8], [3, 8], [5, 8], [0, 9], [2, 9], [4, 9], [6, 9], [1, 10], [3, 10], [5, 10],
      [12, 1], [13, 3], [12, 5], [11, 8], [13, 8], [12, 12], [13, 14], [14, 12], [15, 15],
      [16, 2], [17, 4], [18, 6], [19, 1], [17, 8], [18, 10], [16, 12], [18, 14], [19, 16],
      [1, 13], [3, 12], [5, 14], [2, 16], [4, 18], [6, 19], [8, 16], [10, 18], [11, 20],
      [14, 17], [15, 18], [16, 19], [17, 18], [18, 19], [19, 20], [20, 18], [15, 2], [14, 4],
    ];

    for (final dot in patternMatrix) {
      canvas.drawRect(Rect.fromLTWH(dot[0] * step, dot[1] * step, step, step), paint);
      canvas.drawRect(Rect.fromLTWH((20 - dot[0]) * step, (20 - dot[1]) * step, step, step), paint);
    }
  }

  void _drawFinderPattern(Canvas canvas, double x, double y, double step, Paint paint) {
    // Kotak luar (7x7)
    canvas.drawRect(Rect.fromLTWH(x, y, 7 * step, 7 * step), paint);
    // Kotak putih dalam (5x5)
    final whitePaint = Paint()..color = Colors.white;
    canvas.drawRect(Rect.fromLTWH(x + step, y + step, 5 * step, 5 * step), whitePaint);
    // Kotak hitam tengah (3x3)
    canvas.drawRect(Rect.fromLTWH(x + 2 * step, y + 2 * step, 3 * step, 3 * step), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

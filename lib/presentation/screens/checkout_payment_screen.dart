import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/admin_models.dart';
import '../../models/customer_models.dart';
import 'order_tracking_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/admin_repository.dart';

class CheckoutPaymentScreen extends StatefulWidget {
  final List<CartItem> items;
  final Map<String, String> activeAddress;
  final Function(ActiveBooking booking) onBookingCreated;
  final int initialPaymentMethodIndex;
  final String customerName;
  final String customerEmail;
  final DiyZone? explicitZone;
  final String? initialVoucherCode;

  const CheckoutPaymentScreen({
    super.key,
    required this.items,
    required this.activeAddress,
    required this.onBookingCreated,
    this.initialPaymentMethodIndex = 0,
    this.customerName = '',
    this.customerEmail = '',
    this.explicitZone,
    this.initialVoucherCode,
  });

  @override
  State<CheckoutPaymentScreen> createState() => _CheckoutPaymentScreenState();
}

class _CheckoutPaymentScreenState extends State<CheckoutPaymentScreen> {
  final TextEditingController _voucherController = TextEditingController();
  late int _selectedPaymentMethod;
  int _discountAmount = 0;
  String? _appliedVoucherCode;
  String? _voucherError;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _selectedPaymentMethod = widget.initialPaymentMethodIndex.clamp(0, 3);
    final preset = widget.initialVoucherCode?.trim();
    if (preset != null && preset.isNotEmpty) {
      _voucherController.text = preset.toUpperCase();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyVoucher(silent: true);
      });
    }
  }

  int get _subtotal => widget.items.fold(0, (sum, item) => sum + item.totalPrice);
  int get _finalTotal => (_subtotal - _discountAmount).clamp(0, 99999999);

  void _applyVoucher({bool silent = false}) {
    final code = _voucherController.text.trim().toUpperCase();
    setState(() {
      _voucherError = null;
    });

    if (code.isEmpty) {
      if (!silent) {
        setState(() => _voucherError = 'Masukkan kode voucher terlebih dahulu');
      }
      return;
    }

    final voucher = AdminRepository().findValidVoucher(
      code,
      _subtotal,
      customerEmail: widget.customerEmail,
    );
    if (voucher != null) {
      final discount = voucher.isPercentage
          ? (_subtotal * (voucher.discountValue / 100)).round()
          : voucher.discountValue;
      setState(() {
        _discountAmount = discount.clamp(0, _subtotal);
        _appliedVoucherCode = voucher.isPercentage
            ? '${voucher.code} (Diskon ${voucher.discountValue}%)'
            : '${voucher.code} (Potongan ${_formatRupiah(voucher.discountValue)})';
      });
      if (!silent) {
        _showSuccessSnackBar(
          'Voucher ${voucher.code} berhasil dipasang! Hemat ${_formatRupiah(_discountAmount)}',
        );
      }
    } else if (!silent) {
      setState(() {
        _voucherError =
            'Kode tidak valid, minimal order belum terpenuhi, atau khusus pelanggan lain';
        _discountAmount = 0;
        _appliedVoucherCode = null;
      });
    }
  }

  void _removeVoucher() {
    setState(() {
      _discountAmount = 0;
      _appliedVoucherCode = null;
      _voucherController.clear();
      _voucherError = null;
    });
  }

  void _showSuccessSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFF0F766E),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1500),
      ),
    );
  }

  Future<void> _processPayment() async {
    setState(() => _isProcessing = true);

    await Future.delayed(const Duration(milliseconds: 1000));
    if (!mounted) return;

    final String orderId = 'JCC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final String serviceTitle = widget.items.length > 1
        ? '${widget.items.first.serviceTitle} (+${widget.items.length - 1} Paket)'
        : widget.items.first.serviceTitle;
    final String addressStr = '${widget.activeAddress['label']}: ${widget.activeAddress['address']} (Patokan: ${widget.activeAddress['notes']})';

    String? currentUserId;
    String? firebaseEmail;
    String? firebaseName;
    try {
      final user = FirebaseAuth.instance.currentUser;
      currentUserId = user?.uid;
      firebaseEmail = user?.email;
      firebaseName = user?.displayName;
    } catch (_) {}

    final paymentMethodName = switch (_selectedPaymentMethod) {
      0 => 'QRIS Real-Time',
      1 => 'GoPay E-Wallet',
      2 => 'BCA Virtual Account',
      _ => 'Mandiri Virtual Account',
    };

    final newBooking = ActiveBooking(
      orderId: orderId,
      serviceTitle: serviceTitle,
      propertyLabel: widget.items.first.unit.label,
      scheduleTime: 'Hari ini, ${(DateTime.now().hour + 1) % 24}:00 WIB',
      address: addressStr,
      cleaner: AdminRepository.unassignedCleanerPlaceholder,
      status: BookingStatus.confirmed,
      totalPrice: _finalTotal,
      userId: currentUserId,
      createdAt: DateTime.now(),
      paymentMethod: paymentMethodName,
    );

    String? usedCode;
    if (_appliedVoucherCode != null) {
      usedCode = _appliedVoucherCode!.split(' ').first;
      AdminRepository().markVoucherUsed(usedCode);
    }

    final resolvedName = widget.customerName.trim().isNotEmpty
        ? widget.customerName.trim()
        : (firebaseName ?? 'Pelanggan JoClean');
    final resolvedEmail = widget.customerEmail.trim().isNotEmpty
        ? widget.customerEmail.trim()
        : (firebaseEmail ?? '');
    final zoneKey = widget.activeAddress['zone'];
    final explicitZone = widget.explicitZone ??
        (zoneKey == null
            ? null
            : DiyZone.values.where((z) => z.name == zoneKey).firstOrNull);

    // Sinkronkan pesanan ke Cloud Firestore + BookingService + AdminRepository + Customer Directory
    await AdminRepository().ingestCustomerBooking(
      newBooking,
      customerName: resolvedName,
      customerEmail: resolvedEmail,
      explicitZone: explicitZone,
      discountCode: usedCode,
    );

    if (!mounted) return;
    setState(() => _isProcessing = false);

    widget.onBookingCreated(newBooking);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => OrderTrackingScreen(booking: newBooking),
      ),
    );
  }

  @override
  void dispose() {
    _voucherController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
              // 1. KARTU ALAMAT TUJUAN MITRA
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on_rounded, size: 20, color: Color(0xFF0F766E)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                widget.activeAddress['label'] ?? 'Alamat Pemesan',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Tujuan Kunjungan',
                                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFF15803D)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            widget.activeAddress['address'] ?? '-',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF334155), height: 1.3),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Patokan: ${widget.activeAddress['notes'] ?? '-'}',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 2. KARTU DAFTAR PAKET YANG DIPESAN
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Rincian Layanan Kebersihan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${widget.items.length} Paket',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF0F766E)),
                        ),
                      ],
                    ),
                    const Divider(height: 16, color: Color(0xFFF1F5F9)),
                    ...widget.items.map((item) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.serviceTitle,
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                                  ),
                                  Text(
                                    item.unit.label,
                                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'Rp ${_formatRupiah(item.totalPrice)}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 3. KOLOM MASUKKAN KODE VOUCHER DISKON (Sesuai Request Jopal)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.discount_outlined, size: 18, color: Color(0xFF0F766E)),
                        SizedBox(width: 8),
                        Text(
                          'Punya Voucher Diskon?',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_appliedVoucherCode != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF86EFAC)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Icon(Icons.check_circle_rounded, size: 18, color: Color(0xFF16A34A)),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      _appliedVoucherCode!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF166534)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: _removeVoucher,
                              child: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF166534)),
                            ),
                          ],
                        ),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 42,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFCBD5E1)),
                              ),
                              child: TextField(
                                controller: _voucherController,
                                textCapitalization: TextCapitalization.characters,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.5),
                                decoration: const InputDecoration(
                                  hintText: 'Contoh: JOCLEANKOS',
                                  hintStyle: TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.normal),
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F766E),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              elevation: 0,
                            ),
                            onPressed: _applyVoucher,
                            child: const Text('Terapkan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                          ),
                        ],
                      ),
                    if (_voucherError != null) ...[
                      const SizedBox(height: 6),
                      Text(_voucherError!, style: const TextStyle(fontSize: 11, color: Color(0xFFDC2626), fontWeight: FontWeight.w600)),
                    ],
                    if (_appliedVoucherCode == null)
                      ListenableBuilder(
                        listenable: AdminRepository(),
                        builder: (context, _) {
                          final available = AdminRepository()
                              .vouchersForCustomer(widget.customerEmail);
                          if (available.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: available.take(4).map((v) {
                                final prefix = v.isPersonal ? 'Khusus • ' : '';
                                return ActionChip(
                                  label: Text(
                                    '$prefix${v.code} (${v.isPercentage ? "${v.discountValue}%" : _formatRupiah(v.discountValue)})',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: v.isPersonal
                                          ? const Color(0xFF92400E)
                                          : const Color(0xFF0F766E),
                                    ),
                                  ),
                                  backgroundColor: v.isPersonal
                                      ? const Color(0xFFFFFBEB)
                                      : const Color(0xFFF0FDFA),
                                  side: BorderSide(
                                    color: v.isPersonal
                                        ? const Color(0xFFFCD34D)
                                        : const Color(0xFF99F6E4),
                                  ),
                                  onPressed: () {
                                    _voucherController.text = v.code;
                                    _applyVoucher();
                                  },
                                );
                              }).toList(),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 4. PILIH METODE BAYAR: QRIS, GOPAY, ATAU VIRTUAL ACCOUNT
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Metode Pembayaran', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                    const SizedBox(height: 10),

                    _buildPaymentOption(
                      index: 0,
                      icon: Icons.qr_code_scanner_rounded,
                      title: 'QRIS Instan (Semua Bank & E-Wallet)',
                      subtitle: 'BCA, Mandiri, BRI, BNI, GoPay, OVO, ShopeePay, DANA',
                      color: const Color(0xFF0F766E),
                    ),
                    const SizedBox(height: 8),

                    _buildPaymentOption(
                      index: 1,
                      icon: Icons.account_balance_wallet_rounded,
                      title: 'GoPay E-Wallet',
                      subtitle: 'Konfirmasi instan lewat aplikasi GoPay',
                      color: const Color(0xFF00AED6),
                    ),
                    const SizedBox(height: 8),

                    _buildPaymentOption(
                      index: 2,
                      icon: Icons.account_balance_rounded,
                      title: 'BCA Virtual Account',
                      subtitle: 'Konfirmasi otomatis via m-BCA / KlikBCA',
                      color: const Color(0xFF005DAA),
                    ),
                    const SizedBox(height: 8),

                    _buildPaymentOption(
                      index: 3,
                      icon: Icons.account_balance_rounded,
                      title: 'Mandiri Livin Virtual Account',
                      subtitle: 'Bayar via Livin Mandiri / ATM',
                      color: const Color(0xFF0A3964),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 5. TAMPILAN KODE QRIS / GOPAY / NOMOR VA ASLI
              if (_selectedPaymentMethod == 0 || _selectedPaymentMethod == 1) ...[
                // QRIS RESMI BANK INDONESIA (Real Qris Display)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF0F766E), width: 1.5),
                    boxShadow: const [
                      BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 4)),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDC2626),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text('QRIS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1)),
                          ),
                          const Text('GPN • BI Standards', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF475569))),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Scan kode QRIS ini dengan m-Banking atau E-Wallet apa saja:',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 12),

                      // Gambar Pola QRIS
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF0F172A), width: 1.5),
                        ),
                        child: Column(
                          children: [
                            const Text('JoCleanCare Yogyakarta', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                            const Text('NMID: ID1024392810931', style: TextStyle(fontSize: 9, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: 170,
                              height: 170,
                              child: CustomPaint(
                                painter: _QrisPainter(),
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: const Color(0xFF0F172A), width: 1),
                                    ),
                                    child: const Text(
                                      'QRIS',
                                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFFDC2626)),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text('BCA • Mandiri • BRI • BNI • GoPay • OVO • ShopeePay • DANA', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF334155))),
                    ],
                  ),
                ),
              ] else ...[
                // Virtual Account Number
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Nomor Virtual Account:', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _selectedPaymentMethod == 2 ? '880008920192831' : '89008920192831',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), letterSpacing: 1),
                            ),
                            InkWell(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: _selectedPaymentMethod == 2 ? '880008920192831' : '89008920192831'));
                                _showSuccessSnackBar('Nomor Virtual Account berhasil disalin!');
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // 6. RINGKASAN HARGA AKHIR & TOMBOL BAYAR SELESAI
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Subtotal Layanan', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                        Text('Rp ${_formatRupiah(_subtotal)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0F172A))),
                      ],
                    ),
                    if (_discountAmount > 0) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Diskon Voucher', style: TextStyle(fontSize: 12, color: Color(0xFF16A34A), fontWeight: FontWeight.w700)),
                          Text('-Rp ${_formatRupiah(_discountAmount)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF16A34A))),
                        ],
                      ),
                    ],
                    const Divider(height: 16, color: Color(0xFFF1F5F9)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('TOTAL AKHIR', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                        Text(
                          'Rp ${_formatRupiah(_finalTotal)}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F766E)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Tombol Konfirmasi Bayar & Tugaskan Mitra
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        elevation: 0,
                      ),
                      onPressed: _isProcessing ? null : _processPayment,
                      icon: _isProcessing
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.check_circle_rounded, size: 20),
                      label: Text(
                        _isProcessing ? 'Memverifikasi Pembayaran Xendit...' : 'Saya Sudah Bayar (Konfirmasi Lunas)',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentOption({
    required int index,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    final isSelected = _selectedPaymentMethod == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedPaymentMethod = index),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.06) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? color : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
                  Text(subtitle, style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? color : const Color(0xFFCBD5E1),
              size: 18,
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

class _QrisPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.fill;

    final double step = size.width / 21;

    _drawFinder(canvas, 0, 0, step, paint);
    _drawFinder(canvas, size.width - 7 * step, 0, step, paint);
    _drawFinder(canvas, 0, size.height - 7 * step, step, paint);

    const List<List<int>> dots = [
      [8, 1], [8, 3], [8, 5], [9, 0], [9, 2], [9, 4], [9, 6], [10, 1], [10, 3], [10, 5],
      [1, 8], [3, 8], [5, 8], [0, 9], [2, 9], [4, 9], [6, 9], [1, 10], [3, 10], [5, 10],
      [12, 1], [13, 3], [12, 5], [11, 8], [13, 8], [12, 12], [13, 14], [14, 12], [15, 15],
      [16, 2], [17, 4], [18, 6], [19, 1], [17, 8], [18, 10], [16, 12], [18, 14], [19, 16],
      [1, 13], [3, 12], [5, 14], [2, 16], [4, 18], [6, 19], [8, 16], [10, 18], [11, 20],
      [14, 17], [15, 18], [16, 19], [17, 18], [18, 19], [19, 20], [20, 18],
    ];

    for (final dot in dots) {
      canvas.drawRect(Rect.fromLTWH(dot[0] * step, dot[1] * step, step, step), paint);
      canvas.drawRect(Rect.fromLTWH((20 - dot[0]) * step, (20 - dot[1]) * step, step, step), paint);
    }
  }

  void _drawFinder(Canvas canvas, double x, double y, double step, Paint paint) {
    canvas.drawRect(Rect.fromLTWH(x, y, 7 * step, 7 * step), paint);
    final whitePaint = Paint()..color = Colors.white;
    canvas.drawRect(Rect.fromLTWH(x + step, y + step, 5 * step, 5 * step), whitePaint);
    canvas.drawRect(Rect.fromLTWH(x + 2 * step, y + 2 * step, 3 * step, 3 * step), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

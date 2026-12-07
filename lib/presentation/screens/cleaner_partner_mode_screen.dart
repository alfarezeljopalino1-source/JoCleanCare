import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../../models/admin_models.dart';
import '../../models/customer_models.dart';
import '../../services/admin_repository.dart';
import '../../services/auth_service.dart';
import 'admin_portal_screen.dart';
import 'customer_auth_screen.dart';
import 'customer_home_screen.dart';
import 'live_chat_screen.dart';

class CleanerPartnerModeScreen extends StatefulWidget {
  final String? currentUserEmailOverride;

  const CleanerPartnerModeScreen({
    super.key,
    this.currentUserEmailOverride,
  });

  @override
  State<CleanerPartnerModeScreen> createState() =>
      _CleanerPartnerModeScreenState();
}

class _CleanerPartnerModeScreenState extends State<CleanerPartnerModeScreen> {
  final AdminRepository _repo = AdminRepository();
  final AuthService _authService = AuthService();

  bool _isAuthorized = true;
  int _selectedTab = 0; // 0: Pekerjaan, 1: Riwayat & Ulasan, 2: Dompet & Payout
  bool _onlyMyCluster = false;
  final Set<String> _checkedTasks = {};

  static const List<String> _standardJobChecklist = [
    'Sikat kloset & kerak porselen kamar mandi',
    'Sapu & pel lantai hingga higienis',
    'Lap debu permukaan meja, lemari & rak',
    'Semprot disinfektan & periksa kebersihan akhir',
  ];

  String? get _effectiveEmail =>
      widget.currentUserEmailOverride ?? _authService.currentUserEmail;

  @override
  void initState() {
    super.initState();
    _verifyWorkerAccess();
  }

  void _verifyWorkerAccess() {
    if (_repo.isLoaded) {
      _applyAccessCheck();
      return;
    }
    _repo.ensureLoaded().then((_) {
      if (mounted) _applyAccessCheck();
    });
  }

  void _applyAccessCheck() {
    if (!mounted) return;
    _repo.syncFromBookingService();

    final shouldVerify =
        widget.currentUserEmailOverride != null || Firebase.apps.isNotEmpty;
    if (!shouldVerify) return;

    final email = _effectiveEmail;
    if (AuthService.isAdminEmail(email)) {
      _redirectTo(
        AdminPortalScreen(
          currentUserEmailOverride: widget.currentUserEmailOverride,
        ),
      );
      return;
    }

    if (!_repo.isCleanerEmail(email)) {
      final hasSession =
          _authService.currentUser != null || widget.currentUserEmailOverride != null;
      _redirectTo(
        hasSession
            ? CustomerHomeScreen(
                currentUserEmailOverride: widget.currentUserEmailOverride,
              )
            : const CustomerAuthScreen(),
      );
    }
  }

  void _redirectTo(Widget destination) {
    if (!mounted) return;
    setState(() => _isAuthorized = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => destination),
      );
    });
  }

  Future<void> _handleSignOut() async {
    await _authService.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const CustomerAuthScreen()),
      (route) => false,
    );
  }

  String _formatRupiah(int amount) {
    final formatted = amount.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
        );
    return 'Rp $formatted';
  }

  void _openWithdrawDialog(AdminCleanerAccount cleaner) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Ajukan Pencairan Saldo Pekerja',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Saldo Tersedia: ${_formatRupiah(cleaner.walletBalance)}'),
            const SizedBox(height: 10),
            Text('Rekening Tujuan: ${cleaner.bankAccount}'),
            const SizedBox(height: 6),
            const Text(
              'Biaya Admin: Rp 0 (Pengajuan diteruskan ke Admin Keuangan)',
              style: TextStyle(
                color: Color(0xFF16A34A),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: cleaner.walletBalance > 0
                ? () {
                    _repo.requestPayout(
                      cleanerId: cleaner.profile.id,
                      grossAmount: cleaner.walletBalance,
                      destination: cleaner.bankAccount,
                    );
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Pengajuan pencairan saldo terkirim ke Admin Keuangan.',
                        ),
                        backgroundColor: Color(0xFF0F766E),
                      ),
                    );
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
            ),
            child: const Text('Ajukan Pencairan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAuthorized) {
      return const Scaffold(
        backgroundColor: Color(0xFF0F172A),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF5EEAD4)),
        ),
      );
    }

    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final cleaner = _repo.findCleanerByEmail(_effectiveEmail);
        final displayName = cleaner?.profile.name ??
            _authService.currentUser?.displayName ??
            'Pekerja JoCleanCare';
        final initials = cleaner?.profile.avatarInitials ??
            (displayName.isNotEmpty ? displayName[0].toUpperCase() : 'P');
        final isOnDuty = cleaner?.isOnDuty ?? false;
        final walletBalance = cleaner?.walletBalance ?? 0;
        final totalJobs = cleaner?.profile.totalJobs ?? 0;
        final rating = cleaner?.profile.rating ?? 0.0;

        final assignedActiveOrders = cleaner == null
            ? <AdminOrderRecord>[]
            : _repo.orders
                .where(
                  (o) =>
                      !o.isCancelled &&
                      o.booking.status != BookingStatus.completed &&
                      o.booking.cleaner.id == cleaner.profile.id,
                )
                .toList();

        final availableOpenOrders = (cleaner == null ||
                !isOnDuty ||
                cleaner.verificationStatus != CleanerVerificationStatus.verified)
            ? <AdminOrderRecord>[]
            : _repo.orders
                .where(
                  (o) =>
                      !o.isCancelled &&
                      !o.isAssigned &&
                      o.booking.status == BookingStatus.confirmed &&
                      (!_onlyMyCluster || o.zone == cleaner.subCluster),
                )
                .toList();

        final completedJobs = cleaner == null
            ? <AdminOrderRecord>[]
            : _repo.orders
                .where(
                  (o) =>
                      !o.isCancelled &&
                      o.booking.status == BookingStatus.completed &&
                      o.booking.cleaner.id == cleaner.profile.id,
                )
                .toList();

        final myPayouts = cleaner == null
            ? <AdminPayoutRequest>[]
            : _repo.payouts
                .where((p) => p.cleanerId == cleaner.profile.id)
                .toList();

        return Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Row(
              children: [
                Icon(Icons.badge_rounded, color: Color(0xFF5EEAD4), size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Portal Pekerja JoCleanCare',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF1E293B),
            elevation: 0,
            actions: [
              TextButton.icon(
                onPressed: _handleSignOut,
                icon: const Icon(
                  Icons.logout_rounded,
                  color: Color(0xFFFCA5A5),
                  size: 18,
                ),
                label: const Text(
                  'Keluar Akun',
                  style: TextStyle(
                    color: Color(0xFFFCA5A5),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile & Duty Card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: const Color(0xFF0F766E),
                        child: Text(
                          initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '★ ${rating.toStringAsFixed(2)} • $totalJobs Pekerjaan Selesai',
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 11.5,
                              ),
                            ),
                            if ((_effectiveEmail ?? '').isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                _effectiveEmail!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF5EEAD4),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                            if (cleaner != null) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: cleaner.verificationStatus == CleanerVerificationStatus.verified
                                      ? const Color(0xFF064E3B)
                                      : cleaner.verificationStatus == CleanerVerificationStatus.suspended
                                          ? const Color(0xFF450A0A)
                                          : const Color(0xFF451A03),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  '${cleaner.verificationStatus.label} • ${cleaner.subCluster.label}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: cleaner.verificationStatus == CleanerVerificationStatus.verified
                                        ? const Color(0xFF6EE7B7)
                                        : cleaner.verificationStatus == CleanerVerificationStatus.suspended
                                            ? const Color(0xFFFCA5A5)
                                            : const Color(0xFFFDE68A),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            isOnDuty ? 'SIAGA' : 'OFFLINE',
                            style: TextStyle(
                              color: isOnDuty
                                  ? const Color(0xFF4ADE80)
                                  : const Color(0xFF94A3B8),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Switch.adaptive(
                            value: isOnDuty,
                            activeTrackColor: const Color(0xFF16A34A),
                            onChanged: cleaner == null
                                ? null
                                : (_) => _repo.toggleCleanerDuty(cleaner.profile.id),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (cleaner != null &&
                    cleaner.verificationStatus != CleanerVerificationStatus.verified) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cleaner.verificationStatus == CleanerVerificationStatus.suspended
                          ? const Color(0xFF450A0A)
                          : const Color(0xFF451A03),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: cleaner.verificationStatus == CleanerVerificationStatus.suspended
                            ? const Color(0xFF991B1B)
                            : const Color(0xFF92400E),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              cleaner.verificationStatus == CleanerVerificationStatus.suspended
                                  ? Icons.block_rounded
                                  : Icons.hourglass_top_rounded,
                              color: const Color(0xFFFCD34D),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                cleaner.verificationStatus == CleanerVerificationStatus.suspended
                                    ? 'Akun Mitra Ditangguhkan Admin'
                                    : 'Menunggu ACC Verifikasi KYC Admin',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          cleaner.verificationStatus == CleanerVerificationStatus.suspended
                              ? 'Akun pekerja sedang ditangguhkan oleh Admin. Hubungi Admin untuk aktivasi kembali.'
                              : 'Pendaftaran Anda telah masuk antrean Portal Admin. Setelah Admin memverifikasi SKCK & Surat Sehat, order masuk akan terbuka otomatis.',
                          style: const TextStyle(
                            color: Color(0xFFFDE68A),
                            fontSize: 11.5,
                            height: 1.4,
                          ),
                        ),
                        if (cleaner.verificationStatus == CleanerVerificationStatus.pending) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              const Text(
                                '1. Data & Berkas Terkirim ✓',
                                style: TextStyle(color: Color(0xFF86EFAC), fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                              const Text(
                                '→ 2. Review Admin',
                                style: TextStyle(color: Color(0xFFFCD34D), fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '• Payout: ${cleaner.bankAccount}',
                                style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Wallet Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0F766E), Color(0xFF115E59)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Saldo Penghasilan Pekerja',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFFCCFBF1),
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatRupiah(walletBalance),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: (cleaner != null && walletBalance > 0)
                            ? () => _openWithdrawDialog(cleaner)
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0F766E),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Tarik Dana',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Section Tab Switcher (Pekerjaan | Riwayat & Ulasan | Dompet & Payout)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: Row(
                    children: [
                      _buildTabChip(
                        0,
                        'Pekerjaan (${assignedActiveOrders.length + availableOpenOrders.length})',
                      ),
                      const SizedBox(width: 4),
                      _buildTabChip(1, 'Riwayat (${completedJobs.length})'),
                      const SizedBox(width: 4),
                      _buildTabChip(2, 'Payout (${myPayouts.length})'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (_selectedTab == 0) ...[
                  // Active Assigned Jobs
                  if (assignedActiveOrders.isNotEmpty) ...[
                    const Text(
                      'PEKERJAAN AKTIF ANDA',
                      style: TextStyle(
                        color: Color(0xFF5EEAD4),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final order in assignedActiveOrders)
                      _buildActiveJobCard(order, cleaner!),
                  ],

                  // Incoming Available Orders Header + Cluster Filter
                  if (cleaner != null &&
                      cleaner.verificationStatus == CleanerVerificationStatus.verified)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'ORDER MASUK TERSEDIA',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color(0xFF38BDF8),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: TextButton(
                            onPressed: () =>
                                setState(() => _onlyMyCluster = !_onlyMyCluster),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              minimumSize: Size.zero,
                            ),
                            child: Text(
                              _onlyMyCluster
                                  ? 'Filter: ${cleaner.subCluster.label}'
                                  : 'Semua Wilayah',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF5EEAD4),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (availableOpenOrders.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    for (final order in availableOpenOrders)
                      _buildIncomingOrderCard(order, cleaner!),
                  ],

                  // Empty State
                  if (assignedActiveOrders.isEmpty && availableOpenOrders.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 38,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF334155)),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.radar_rounded,
                            size: 46,
                            color: Color(0xFF475569),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Belum ada pekerjaan aktif atau order masuk',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isOnDuty
                                ? 'Pesanan baru dari pelanggan atau penugasan Admin akan langsung tampil di sini.'
                                : 'Aktifkan status SIAGA di atas untuk mulai menerima orderan.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                ] else if (_selectedTab == 1) ...[
                  _buildCompletedHistorySection(completedJobs),
                ] else ...[
                  _buildPayoutHistorySection(cleaner, myPayouts),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTabChip(int index, String label) {
    final active = _selectedTab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedTab = index),
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF0F766E) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : const Color(0xFF94A3B8),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompletedHistorySection(List<AdminOrderRecord> jobs) {
    if (jobs.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF334155)),
        ),
        child: const Column(
          children: [
            Icon(Icons.history_rounded, size: 42, color: Color(0xFF475569)),
            SizedBox(height: 10),
            Text(
              'Belum ada riwayat pekerjaan selesai',
              style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 4),
            Text(
              'Pekerjaan yang selesai beserta ulasan bintang dari pelanggan akan tampil di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (final job in jobs)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      job.booking.orderId,
                      style: const TextStyle(color: Color(0xFF5EEAD4), fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '+${_formatRupiah((job.booking.totalPrice * (1.0 - AdminRepository.platformFeeRate)).round())}',
                      style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  job.booking.serviceTitle,
                  style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  '${job.customerName} • ${job.booking.address}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
                ),
                if (job.booking.userRating != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.star_rounded, size: 15, color: Color(0xFFFBBF24)),
                        const SizedBox(width: 4),
                        Text(
                          job.booking.userRating!.toStringAsFixed(1),
                          style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 11.5, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            job.booking.userReview ?? 'Selesai dengan baik',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildPayoutHistorySection(
    AdminCleanerAccount? cleaner,
    List<AdminPayoutRequest> payouts,
  ) {
    if (payouts.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF334155)),
        ),
        child: Column(
          children: [
            const Icon(Icons.account_balance_wallet_outlined, size: 42, color: Color(0xFF475569)),
            const SizedBox(height: 10),
            const Text(
              'Belum ada riwayat pencairan saldo',
              style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Rekening terdaftar: ${cleaner?.bankAccount ?? "Belum diisi"}. Tarik dana setelah upah terkumpul.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (final p in payouts)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${p.id} • ${p.destination}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        p.requestedAt,
                        style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatRupiah(p.netAmount),
                      style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 12.5, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      p.status.label,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: p.status == PayoutStatus.approved
                            ? const Color(0xFF4ADE80)
                            : p.status == PayoutStatus.rejected
                                ? const Color(0xFFFCA5A5)
                                : const Color(0xFFFDE68A),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  void _openReportFieldIssueDialog(AdminOrderRecord order, AdminCleanerAccount cleaner) {
    final issueCtrl = TextEditingController();
    final roomCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Lapor Kendala Order ${order.booking.orderId}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: roomCtrl,
              decoration: const InputDecoration(
                labelText: 'Lokasi / Nomor Kamar',
                hintText: 'Contoh: Kamar 04 / Area Dapur',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: issueCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Detail Kendala / Kerusakan',
                hintText: 'Contoh: Kran wastafel bocor atau butuh alat tambahan',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              if (issueCtrl.text.trim().isEmpty) return;
              _repo.createIncident(
                propertyName: order.booking.address,
                room: roomCtrl.text.trim().isEmpty ? order.booking.propertyLabel : roomCtrl.text.trim(),
                issue: issueCtrl.text.trim(),
                reportedBy: cleaner.profile.name,
                priority: 'Sedang',
              );
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Laporan kendala dikirim ke Admin Operasi.'),
                  backgroundColor: Color(0xFF0F766E),
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F766E), foregroundColor: Colors.white),
            child: const Text('Kirim Laporan'),
          ),
        ],
      ),
    );
  }

  Widget _buildIncomingOrderCard(
    AdminOrderRecord order,
    AdminCleanerAccount cleaner,
  ) {
    final netFee =
        (order.booking.totalPrice * (1.0 - AdminRepository.platformFeeRate))
            .round();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF38BDF8), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF0284C7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  order.booking.orderId,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                order.zone.label,
                style: const TextStyle(
                  color: Color(0xFFFDE68A),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            order.booking.serviceTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${order.booking.address} (Pemesan: ${order.customerName})',
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Jadwal: ${order.booking.scheduleTime}',
                style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
              ),
              Text(
                'Upah Bersih: ${_formatRupiah(netFee)}',
                style: const TextStyle(
                  color: Color(0xFF4ADE80),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () =>
                  _repo.acceptCleanerJob(order.booking.orderId, cleaner),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Ambil & Menuju Lokasi',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveJobCard(
    AdminOrderRecord order,
    AdminCleanerAccount cleaner,
  ) {
    final status = order.booking.status;
    final isConfirmed = status == BookingStatus.confirmed;
    final isOnTheWay = status == BookingStatus.onTheWay;
    final isInProgress = status == BookingStatus.inProgress;
    final customerNotes = _repo.ticketsForCustomer(orderId: order.booking.orderId);
    final netFee =
        (order.booking.totalPrice * (1.0 - AdminRepository.platformFeeRate))
            .round();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order.booking.orderId,
                style: const TextStyle(
                  color: Color(0xFF5EEAD4),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isInProgress
                      ? const Color(0xFF16A34A)
                      : isOnTheWay
                          ? const Color(0xFF0284C7)
                          : const Color(0xFFD97706),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  order.booking.status.label.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            order.booking.serviceTitle,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            order.booking.address,
            style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            'Pemesan: ${order.customerName} (${order.customerPhone}) • Upah: ${_formatRupiah(netFee)}',
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
          ),
          if (customerNotes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Text(
                'Catatan Customer: "${customerNotes.first.lastMessage}"',
                style: const TextStyle(color: Color(0xFFBAE6FD), fontSize: 11.5),
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (isConfirmed)
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () => _repo.updateOrderStatus(
                  order.booking.orderId,
                  BookingStatus.onTheWay,
                ),
                icon: const Icon(Icons.directions_bike_rounded, size: 18),
                label: const Text('Berangkat Menuju Lokasi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            )
          else if (isOnTheWay)
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () => _repo.updateOrderStatus(
                  order.booking.orderId,
                  BookingStatus.inProgress,
                ),
                icon: const Icon(Icons.location_on_rounded, size: 18),
                label: const Text('Check-in Lokasi & Mulai Kerja'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F766E),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            )
          else ...[
            const Divider(color: Color(0xFF334155), height: 20),
            const Text(
              'Checklist Tugas Kebersihan:',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 6),
            for (int i = 0; i < _standardJobChecklist.length; i++)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  _standardJobChecklist[i],
                  style: TextStyle(
                    color: _checkedTasks.contains('${order.booking.orderId}_$i')
                        ? const Color(0xFF94A3B8)
                        : Colors.white,
                    fontSize: 12,
                  ),
                ),
                value: _checkedTasks.contains('${order.booking.orderId}_$i'),
                activeColor: const Color(0xFF16A34A),
                onChanged: (val) {
                  setState(() {
                    final key = '${order.booking.orderId}_$i';
                    if (val == true) {
                      _checkedTasks.add(key);
                    } else {
                      _checkedTasks.remove(key);
                    }
                  });
                },
              ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () async {
                  await _repo.completeCleanerJob(
                    order.booking.orderId,
                    cleaner.profile.id,
                  );
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Pekerjaan selesai! Upah ${_formatRupiah(netFee)} masuk ke saldo pekerja.',
                      ),
                      backgroundColor: const Color(0xFF16A34A),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Selesaikan Pekerjaan & Klaim Upah',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LiveChatScreen(
                        interlocutorName: order.customerName,
                        orderId: order.booking.orderId,
                        isCleanerSender: true,
                        cleanerName: cleaner.profile.name,
                      ),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF5EEAD4),
                  side: const BorderSide(color: Color(0xFF0F766E)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
                label: Text(
                  order.chatMessages.isNotEmpty
                      ? 'Chat Customer (${order.chatMessages.length})'
                      : 'Chat Customer',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openReportFieldIssueDialog(order, cleaner),
                icon: const Icon(Icons.report_problem_outlined, size: 15, color: Color(0xFFFDE68A)),
                label: const Text(
                  'Lapor Kendala Lokasi ke Admin',
                  style: TextStyle(color: Color(0xFFFDE68A), fontSize: 11.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

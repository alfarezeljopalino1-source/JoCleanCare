import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/admin_models.dart';
import '../../models/customer_models.dart';
import '../../services/admin_repository.dart';
import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../widgets/cleaner_credential_card.dart';
import '../widgets/cleaner_verification_dialog.dart';
import '../widgets/split_bill_sheet.dart';
import 'live_chat_screen.dart';

class OrderTrackingScreen extends StatelessWidget {
  final ActiveBooking booking;

  const OrderTrackingScreen({
    super.key,
    required this.booking,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text('Status Pembersihan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => _openHelpModal(context),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: AdminRepository(),
        builder: (context, _) {
          return StreamBuilder<ActiveBooking?>(
            stream: BookingService().streamBookingById(booking.orderId),
            builder: (context, snapshot) {
              final adminRec = AdminRepository()
                  .orders
                  .where((o) => o.booking.orderId == booking.orderId)
                  .firstOrNull;
              final liveBooking = adminRec?.booking ?? snapshot.data ?? booking;
              final isCancelled = adminRec?.isCancelled ?? false;
              final warrantyStatus =
                  adminRec?.warrantyStatus ?? WarrantyClaimStatus.none;

          int currentStepIndex;
          switch (liveBooking.status) {
            case BookingStatus.confirmed:
              currentStepIndex = 0;
              break;
            case BookingStatus.onTheWay:
              currentStepIndex = 1;
              break;
            case BookingStatus.inProgress:
              currentStepIndex = 2;
              break;
            case BookingStatus.completed:
              currentStepIndex = 3;
              break;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Order ID Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('NO. PESANAN', style: AppTypography.overline),
                          Text(liveBooking.orderId, style: AppTypography.monoNumber.copyWith(fontSize: 14)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(liveBooking.serviceTitle, style: AppTypography.headline),
                      const SizedBox(height: 4),
                      Text(liveBooking.propertyLabel, style: AppTypography.caption),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.location_on_rounded,
                            size: 16,
                            color: liveBooking.address.isNotEmpty ? const Color(0xFF0F766E) : const Color(0xFFE11D48),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              liveBooking.address.isNotEmpty
                                  ? liveBooking.address
                                  : 'Alamat Belum Diatur (Mitra akan menghubungi untuk konfirmasi lokasi)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: liveBooking.address.isNotEmpty ? FontWeight.w500 : FontWeight.w600,
                                color: liveBooking.address.isNotEmpty ? const Color(0xFF334155) : const Color(0xFFE11D48),
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isCancelled || warrantyStatus != WarrantyClaimStatus.none) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isCancelled || warrantyStatus == WarrantyClaimStatus.refunded
                          ? const Color(0xFFFEF2F2)
                          : const Color(0xFFFEF7EC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isCancelled || warrantyStatus == WarrantyClaimStatus.refunded
                            ? const Color(0xFFFECACA)
                            : const Color(0xFFFDE68A),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isCancelled
                              ? Icons.cancel_outlined
                              : Icons.verified_outlined,
                          size: 18,
                          color: isCancelled ||
                                  warrantyStatus == WarrantyClaimStatus.refunded
                              ? const Color(0xFFB91C1C)
                              : const Color(0xFFB45309),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isCancelled
                                ? 'Pesanan dibatalkan. ${adminRec?.paymentStatus == AdminPaymentStatus.refunded ? "Dana telah dikembalikan." : ""}'
                                : 'Status Garansi 24 Jam: ${warrantyStatus.label}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isCancelled ||
                                      warrantyStatus == WarrantyClaimStatus.refunded
                                  ? const Color(0xFFB91C1C)
                                  : const Color(0xFFB45309),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Timeline Steps (Dynamic Real-Time Progres)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('PROGRES KEBERSIHAN', style: AppTypography.overline),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F766E).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        liveBooking.status.label,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F766E),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      _buildTimelineItem(
                        title: 'Pesanan Dikonfirmasi',
                        subtitle: liveBooking.cleaner.id == 'cleaner_default'
                            ? 'Pembayaran diterima. Menunggu penugasan mitra di area Anda.'
                            : 'Mitra ${liveBooking.cleaner.name} telah ditugaskan dan menyetujui jadwal.',
                        isDone: currentStepIndex >= 0,
                        isCurrent: currentStepIndex == 0,
                        isLast: false,
                      ),
                      _buildTimelineItem(
                        title: 'Mitra Menuju Lokasi Anda',
                        subtitle: 'Estimasi tiba dalam 12-18 menit (Membawa perlengkapan).',
                        isDone: currentStepIndex >= 1,
                        isCurrent: currentStepIndex == 1,
                        isLast: false,
                      ),
                      _buildTimelineItem(
                        title: 'Check-in & Pembersihan Dimulai',
                        subtitle: 'Verifikasi checklist dan sanitasi area sesuai SOP.',
                        isDone: currentStepIndex >= 2,
                        isCurrent: currentStepIndex == 2,
                        isLast: false,
                      ),
                      _buildTimelineItem(
                        title: 'Inspeksi & Serah Terima Selesai',
                        subtitle: 'Pelanggan memeriksa hasil dan memberikan ulasan bintang.',
                        isDone: currentStepIndex >= 3,
                        isCurrent: currentStepIndex == 3,
                        isLast: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Cleaner Profile Card
                CleanerCredentialCard(cleaner: liveBooking.cleaner),
                const SizedBox(height: 16),

                // Action Buttons (Chat, WA, Batalkan / Klaim Garansi)
                _buildActionButtons(context, liveBooking, isCancelled, warrantyStatus),
                const SizedBox(height: 16),

                // Fitur Unggulan & Nilai Tambah
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.slate200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'FITUR & DOKUMEN PESANAN',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.slate500,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                if (liveBooking.cleaner.id == 'cleaner_default') {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Lencana keamanan SKCK tersedia setelah mitra ditugaskan oleh Admin.'),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                  return;
                                }
                                showDialog(
                                  context: context,
                                  builder: (ctx) => CleanerVerificationDialog(cleaner: liveBooking.cleaner),
                                );
                              },
                              icon: const Icon(Icons.verified_user_rounded, size: 15),
                              label: const Text('Verifikasi SKCK', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF16A34A),
                                side: const BorderSide(color: Color(0xFF86EFAC)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                  constraints: const BoxConstraints(maxWidth: 480),
                                  builder: (ctx) => SplitBillSheet(
                                    totalAmount: liveBooking.totalPrice,
                                    orderId: liveBooking.orderId,
                                    serviceTitle: liveBooking.serviceTitle,
                                  ),
                                );
                              },
                              icon: const Icon(Icons.call_split_rounded, size: 15),
                              label: const Text('Split Bill', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF0F766E),
                                side: const BorderSide(color: Color(0xFF99F6E4)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
            },
          );
        },
      ),
    );
  }

  // Modal Lembar Pusat Bantuan & FAQ
  void _openHelpModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.help_outline_rounded, color: Color(0xFF0F766E), size: 22),
                      SizedBox(width: 8),
                      Text(
                        'Pusat Bantuan Pesanan',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF64748B), size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Text(
                'Ada kendala dengan kunjungan mitra Anda? Kami siaga 24/7',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified_user_rounded, color: Color(0xFF16A34A), size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Garansi Bersih Ulang 24 Jam aktif untuk pesanan #${booking.orderId}.',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF166534), fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () async {
                  Navigator.pop(context);
                  final String message = Uri.encodeComponent(
                    'Halo Admin & CS JoCleanCare, saya customer butuh bantuan terkait pesanan #${booking.orderId} (${booking.serviceTitle}). Mohon bantuannya ya kak. Terima kasih!',
                  );
                  final Uri waUri = Uri.parse('https://wa.me/6285382191181?text=$message');
                  if (await canLaunchUrl(waUri)) {
                    await launchUrl(waUri, mode: LaunchMode.externalApplication);
                  } else {
                    await launchUrl(waUri, mode: LaunchMode.platformDefault);
                  }
                },
                icon: const Icon(Icons.chat_rounded, size: 18),
                label: const Text('Hubungi CS WhatsApp JoCleanCare (24 Jam)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openWarrantyClaimDialog(
    BuildContext context,
    ActiveBooking liveBooking,
  ) async {
    final reasonCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Klaim Garansi Bersih Ulang 24 Jam',
          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Keluhan / area yang perlu dibersihkan ulang',
            hintText: 'Contoh: Kerak kamar mandi masih tersisa',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD97706),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              AdminRepository().claimOrderWarranty(
                liveBooking.orderId,
                reason: reasonCtrl.text.trim(),
              );
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Klaim garansi 24 jam diteruskan ke Admin Operasi.'),
                  backgroundColor: Color(0xFF0F766E),
                ),
              );
            },
            child: const Text('Kirim Klaim'),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    ActiveBooking liveBooking,
    bool isCancelled,
    WarrantyClaimStatus warrantyStatus,
  ) {
    final matchedCleaner = AdminRepository()
        .cleaners
        .where((c) => c.profile.id == liveBooking.cleaner.id)
        .firstOrNull;
    final rawPhone = matchedCleaner?.phoneNumber ?? '';
    final digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final waNumber = digits.startsWith('0')
        ? '62${digits.substring(1)}'
        : (digits.startsWith('62') ? digits : '6285382191181');
    final hasAssignedPhone = digits.length >= 8;
    final adminRec = AdminRepository()
        .orders
        .where((o) => o.booking.orderId == liveBooking.orderId)
        .firstOrNull;
    final chatCount = adminRec?.chatMessages.length ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: const BorderSide(color: AppColors.brandPrimary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => LiveChatScreen(
                        interlocutorName: liveBooking.cleaner.id == 'cleaner_default'
                            ? 'Menunggu Mitra Kebersihan'
                            : liveBooking.cleaner.name,
                        orderId: liveBooking.orderId,
                        customerEmail: AuthService().currentUserEmail,
                        customerName: adminRec?.customerName ??
                            AuthService().currentUser?.displayName,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18, color: AppColors.brandPrimary),
                label: Text(
                  chatCount > 0 ? 'Chat Mitra ($chatCount)' : 'Chat Mitra',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.brandPrimary),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
                onPressed: () async {
                  final text = Uri.encodeComponent(
                    hasAssignedPhone
                        ? 'Halo ${liveBooking.cleaner.name}, saya pemesan order ${liveBooking.orderId}.'
                        : 'Halo Admin JoCleanCare, mohon info order ${liveBooking.orderId}.',
                  );
                  final Uri waUri = Uri.parse('https://wa.me/$waNumber?text=$text');
                  if (await canLaunchUrl(waUri)) {
                    await launchUrl(waUri, mode: LaunchMode.externalApplication);
                  }
                },
                icon: const Icon(Icons.phone_in_talk_rounded, size: 18),
                label: Text(
                  hasAssignedPhone ? 'WA Mitra' : 'WA Admin',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
        if (!isCancelled && liveBooking.status == BookingStatus.confirmed) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              AdminRepository().cancelCustomerOrder(liveBooking.orderId);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Pesanan dibatalkan dan disinkronkan ke Admin.'),
                  backgroundColor: Color(0xFFDC2626),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
              side: const BorderSide(color: Color(0xFFFECACA)),
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.cancel_outlined, size: 17),
            label: const Text('Batalkan Pesanan Ini', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ] else if (!isCancelled &&
            liveBooking.status == BookingStatus.completed &&
            warrantyStatus == WarrantyClaimStatus.none) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _openWarrantyClaimDialog(context, liveBooking),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFB45309),
              side: const BorderSide(color: Color(0xFFFDE68A)),
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.shield_outlined, size: 17),
            label: const Text('Ajukan Klaim Garansi 24 Jam', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ],
    );
  }

  Widget _buildTimelineItem({
    required String title,
    required String subtitle,
    required bool isDone,
    required bool isCurrent,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCurrent
                      ? AppColors.brandPrimary
                      : (isDone ? AppColors.brandPrimaryLight : AppColors.slate100),
                  border: Border.all(
                    color: isDone || isCurrent ? AppColors.brandPrimary : AppColors.slate200,
                    width: 2,
                  ),
                ),
                child: isDone
                    ? const Icon(Icons.check, size: 12, color: AppColors.brandPrimaryDark)
                    : null,
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isDone ? AppColors.brandPrimary : AppColors.slate200,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
                      color: isCurrent ? AppColors.brandPrimaryDark : AppColors.slate800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppTypography.caption),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

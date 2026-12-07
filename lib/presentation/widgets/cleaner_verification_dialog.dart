import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../models/customer_models.dart';

class CleanerVerificationDialog extends StatelessWidget {
  final CleanerProfile cleaner;

  const CleanerVerificationDialog({
    super.key,
    required this.cleaner,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Security Header Icon
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF86EFAC), width: 2),
                ),
                child: const Icon(
                  Icons.verified_user_rounded,
                  color: Color(0xFF16A34A),
                  size: 30,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Lencana Keamanan & Verifikasi Mitra',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slate900,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              const Text(
                'Mitra resmi telah lolos uji latar belakang & verifikasi kepolisian',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.slate500,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // Cleaner ID Card Mock
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.slate50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.slate200),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: const Color(0xFF0F766E),
                      child: Text(
                        cleaner.avatarInitials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  cleaner.name,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.slate900,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.check_circle_rounded, size: 15, color: Color(0xFF16A34A)),
                            ],
                          ),
                          Text(
                            cleaner.role,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF0F766E),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'ID Mitra: #JCC-${cleaner.id.toUpperCase()} • Rating ★ ${cleaner.rating}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.slate500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 4 Verification Badges Checklist
              _buildVerificationRow(
                icon: Icons.shield_rounded,
                title: 'SKCK Kepolisian (Polres Sleman)',
                subtitle: 'Nomor: SKCK/YANMIN/2026/0912 - Bersih dari Catatan Kriminal',
                isPassed: cleaner.isVerifiedPoliceRecord,
              ),
              const SizedBox(height: 8),
              _buildVerificationRow(
                icon: Icons.medical_services_rounded,
                title: 'Surat Keterangan Sehat & Vaksin',
                subtitle: 'Bebas penyakit menular & tes berkala',
                isPassed: cleaner.isHealthCheckPassed,
              ),
              const SizedBox(height: 8),
              _buildVerificationRow(
                icon: Icons.badge_rounded,
                title: 'Verifikasi KTP & Biometrik Wajah',
                subtitle: 'Identitas resmi terdaftar di database Disdukcapil',
                isPassed: true,
              ),
              const SizedBox(height: 8),
              _buildVerificationRow(
                icon: Icons.home_repair_service_rounded,
                title: 'Sertifikasi Standard Cleaning JoCleanCare',
                subtitle: 'Lulus pelatihan SOP higienitas & penanganan chemical',
                isPassed: true,
              ),
              const SizedBox(height: 16),

              // Simulated Dynamic QR Code for On-site Scan
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDFA),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF99F6E4)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFF0F766E)),
                      ),
                      child: const Icon(Icons.qr_code_2_rounded, size: 28, color: Color(0xFF0F766E)),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Scan QR Badge saat Mitra Tiba',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F766E),
                            ),
                          ),
                          Text(
                            'Pastikan seragam & kartu identitas mitra cocok sebelum mengizinkan masuk.',
                            style: TextStyle(fontSize: 10.5, color: AppColors.slate600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Close Button
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Tutup & Mengerti',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerificationRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isPassed,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.slate200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isPassed ? Icons.check_circle_rounded : Icons.cancel_rounded,
            color: isPassed ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.slate900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.slate500,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

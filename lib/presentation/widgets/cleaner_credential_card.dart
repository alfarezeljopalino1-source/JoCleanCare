import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/customer_models.dart';

class CleanerCredentialCard extends StatelessWidget {
  final CleanerProfile cleaner;

  const CleanerCredentialCard({
    super.key,
    required this.cleaner,
  });

  @override
  Widget build(BuildContext context) {
    final bool isUnassigned = cleaner.id == 'cleaner_default';
    final bool isVerified = !isUnassigned &&
        (cleaner.isVerifiedPoliceRecord || cleaner.isHealthCheckPassed);

    return Container(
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
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: isUnassigned ? AppColors.slate100 : AppColors.slate800,
                child: isUnassigned
                    ? const Icon(Icons.person_search_rounded, color: AppColors.slate500, size: 22)
                    : Text(
                        cleaner.avatarInitials,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            cleaner.name,
                            style: AppTypography.title,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isVerified) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.verified, size: 16, color: AppColors.brandAccent),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(cleaner.role, style: AppTypography.caption),
                  ],
                ),
              ),
              if (isUnassigned)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Dalam Antrean',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFB45309),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.star, size: 14, color: AppColors.warning),
                      const SizedBox(width: 4),
                      Text(
                        cleaner.rating.toString(),
                        style: AppTypography.caption.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (!isUnassigned) ...[
            const SizedBox(height: 14),
            const Divider(height: 1, color: AppColors.borderSubtle),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _buildMetricItem('${cleaner.totalJobs}', 'Order Sukses')),
                Container(width: 1, height: 28, color: AppColors.borderSubtle),
                Expanded(child: _buildMetricItem('${cleaner.experienceYears} Thn', 'Pengalaman')),
                Container(width: 1, height: 28, color: AppColors.borderSubtle),
                Expanded(child: _buildMetricItem('100%', 'Tingkat Hadir')),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: isUnassigned ? const Color(0xFFFFFBEB) : AppColors.slate50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isUnassigned ? const Color(0xFFFDE68A) : AppColors.borderSubtle,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isUnassigned ? Icons.schedule_rounded : Icons.shield_outlined,
                  size: 16,
                  color: isUnassigned ? const Color(0xFFD97706) : AppColors.brandPrimary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isUnassigned
                        ? 'Admin sedang mencocokkan mitra terverifikasi terdekat di zona layanan Anda.'
                        : 'Lolos Verifikasi Identitas KTP, Bebas Catatan Kriminal & Tes Medis',
                    style: AppTypography.caption.copyWith(
                      fontSize: 11,
                      color: isUnassigned ? const Color(0xFF92400E) : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String val, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Text(
            val,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.monoNumber.copyWith(fontSize: 15),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/customer_models.dart';

class ActiveJobTrackerBanner extends StatelessWidget {
  final ActiveBooking booking;
  final VoidCallback onTapTrack;

  const ActiveJobTrackerBanner({
    super.key,
    required this.booking,
    required this.onTapTrack,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.slate900,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.slate800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.brandPrimaryLight,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'PESANAN SEDANG BERJALAN',
                    style: AppTypography.overline.copyWith(
                      color: AppColors.brandPrimaryLight,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.slate800,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  booking.status.label,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            booking.serviceTitle,
            style: AppTypography.title.copyWith(color: AppColors.white),
          ),
          const SizedBox(height: 4),
          Text(
            '${booking.propertyLabel} • ${booking.scheduleTime}',
            style: AppTypography.caption.copyWith(color: AppColors.slate400),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.slate800),
          const SizedBox(height: 12),
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.brandPrimary,
                child: Text(
                  booking.cleaner.avatarInitials,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.cleaner.name,
                      style: AppTypography.bodyMedium.copyWith(color: AppColors.white),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.star, size: 12, color: AppColors.warning),
                        const SizedBox(width: 4),
                        Text(
                          '${booking.cleaner.rating} (${booking.cleaner.totalJobs} tugas)',
                          style: AppTypography.caption.copyWith(color: AppColors.slate400),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  minimumSize: Size.zero,
                ),
                onPressed: onTapTrack,
                child: const Text('Detail & Lacak', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

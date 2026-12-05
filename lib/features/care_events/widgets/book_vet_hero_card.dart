import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../utils/care_format.dart';

class BookVetHeroCard extends StatelessWidget {
  final VoidCallback onTap;

  /// Lowest consultation fee across listed vets; hidden when unknown.
  final int? startingFee;

  /// Average vet rating; hidden when there are no ratings yet.
  final double? rating;

  /// Number of verified clinics currently accepting bookings.
  final int? clinicCount;

  const BookVetHeroCard({
    super.key,
    required this.onTap,
    this.startingFee,
    this.rating,
    this.clinicCount,
  });

  @override
  Widget build(BuildContext context) {
    final hasFee = startingFee != null && startingFee! > 0;
    final hasRating = rating != null && rating! > 0;
    final hasClinics = clinicCount != null && clinicCount! > 0;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                hasClinics
                    ? '$clinicCount verified clinic${clinicCount == 1 ? '' : 's'} open'
                    : 'Verified veterinary clinics',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const Spacer(),
              if (hasRating)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      rating!.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Book an in-clinic visit',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasFee
                ? 'Schedule a checkup, vaccination, or consultation starting from ${formatFee(startingFee!)}.'
                : 'Schedule a checkup, vaccination, or consultation with a verified veterinarian.',
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.terracotta,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Find a clinic'),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

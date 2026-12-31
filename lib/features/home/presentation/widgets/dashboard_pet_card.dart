import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/utils/pet_age_formatter.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../auth/domain/entities/user_entity.dart';

/// Dashboard Pet Card
/// Claymorphism card for displaying user's pet in horizontal carousel
class DashboardPetCard extends StatelessWidget {
  final PetEntity pet;
  final bool isActive;
  final VoidCallback? onTap;
  final VoidCallback? onActivate;

  const DashboardPetCard({
    super.key,
    required this.pet,
    this.isActive = false,
    this.onTap,
    this.onActivate,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = pet.effectiveImageUrl != null && pet.effectiveImageUrl!.startsWith('http');
    final ageString = formatPetAge(pet.dateOfBirth?.toIso8601String() ?? '');
    final breed = pet.breed?.isNotEmpty == true ? pet.breed! : 'Mixed Breed';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        child: Container(
          width: 150,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
            border: Border.all(
              color: isActive ? AppColors.primary : AppColors.border,
              width: isActive ? 2.5 : 1.5,
            ),
            boxShadow: AppSpacing.clayShadow(elevation: isActive ? 1.2 : 0.8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pet Image
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppSpacing.radiusXl),
                    ),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: hasImage
                          ? AppNetworkImage(
                              imageUrl: pet.effectiveImageUrl!,
                              fit: BoxFit.cover,
                              backgroundColor: AppColors.surfaceVariant,
                              transformationWidth: 300,
                            )
                          : _buildNoImageFallback(),
                    ),
                  ),
                  // Active badge
                  if (isActive)
                    Positioned(
                      top: AppSpacing.sm,
                      left: AppSpacing.sm,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_circle_rounded, size: 10, color: AppColors.onPrimary),
                            const SizedBox(width: 2),
                            Text(
                              'Active',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.onPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // Activate button (if not active)
                  if (!isActive && onActivate != null)
                    Positioned(
                      top: AppSpacing.sm,
                      right: AppSpacing.sm,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: onActivate,
                          borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.xs),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.9),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.radio_button_unchecked_rounded,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              // Pet Info
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name + Age
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            pet.name,
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (ageString.isNotEmpty) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                            ),
                            child: Text(
                              ageString,
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    // Breed + Gender
                    Row(
                      children: [
                        Icon(
                          Icons.pets_rounded,
                          size: 12,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            breed,
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (pet.gender?.isNotEmpty == true) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Icon(
                            pet.gender!.toLowerCase().contains('female')
                                ? Icons.female_rounded
                                : Icons.male_rounded,
                            size: 12,
                            color: AppColors.textMuted,
                          ),
                        ],
                      ],
                    ),
                    // Vaccination status (if available)
                    if (pet.vaccinationStatus?.isNotEmpty == true) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Icon(
                            pet.vaccinationStatus!.toLowerCase() == 'up to date'
                                ? Icons.verified_rounded
                                : Icons.schedule_rounded,
                            size: 11,
                            color: pet.vaccinationStatus!.toLowerCase() == 'up to date'
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            pet.vaccinationStatus!,
                            style: AppTypography.labelSmall.copyWith(
                              color: pet.vaccinationStatus!.toLowerCase() == 'up to date'
                                  ? AppColors.success
                                  : AppColors.warning,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoImageFallback() {
    return Container(
      color: AppColors.surfaceVariant,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.pets_rounded, size: 24, color: AppColors.primary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              pet.name.isNotEmpty ? pet.name : 'Pet',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
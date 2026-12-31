import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../providers/dashboard_provider.dart';

/// Upcoming Care Card
/// Claymorphism card for displaying upcoming care events
class UpcomingCareCard extends StatelessWidget {
  final UpcomingCareItem item;

  const UpcomingCareCard({
    super.key,
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = item.petImageUrl.isNotEmpty && item.petImageUrl.startsWith('http');
    final isUrgent = item.scheduledDate.difference(DateTime.now()).inDays <= 1;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          // TODO: Navigate to care event detail
        },
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(
              color: isUrgent ? AppColors.warning.withValues(alpha: 0.5) : AppColors.border,
              width: isUrgent ? 1.5 : 1,
            ),
            boxShadow: AppSpacing.clayShadow(elevation: isUrgent ? 1.2 : 0.8),
          ),
          child: Row(
            children: [
              // Pet Avatar
              Hero(
                tag: 'care-pet-${item.petId}',
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: hasImage
                        ? AppNetworkImage(
                            imageUrl: item.petImageUrl,
                            fit: BoxFit.cover,
                            backgroundColor: AppColors.surfaceVariant,
                            transformationWidth: 150,
                          )
                        : Container(
                            color: AppColors.primaryContainer,
                            child: Center(
                              child: Text(
                                item.petName.isNotEmpty ? item.petName[0].toUpperCase() : 'P',
                                style: AppTypography.headingSmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),

              // Care Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title + Type Badge
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        _buildTypeBadge(item.type),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    // Pet Name + Description
                    Row(
                      children: [
                        Text(
                          item.petName,
                          style: AppTypography.labelMedium.copyWith(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            '· ${item.description}',
                            style: AppTypography.labelMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    // Date & Location
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 12,
                          color: isUrgent ? AppColors.warning : AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatDate(item.scheduledDate),
                          style: AppTypography.labelSmall.copyWith(
                            color: isUrgent ? AppColors.warning : AppColors.textSecondary,
                            fontWeight: isUrgent ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                        if (item.location != null) ...[
                          const SizedBox(width: AppSpacing.md),
                          Icon(
                            Icons.location_on_rounded,
                            size: 12,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              item.location!,
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (item.vetName != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Icon(
                            Icons.medical_services_rounded,
                            size: 12,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Dr. ${item.vetName}',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // Time Remaining / Status
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: isUrgent
                          ? AppColors.warningContainer
                          : AppColors.successContainer,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                      border: Border.all(
                        color: isUrgent
                            ? AppColors.warning.withValues(alpha: 0.3)
                            : AppColors.success.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      item.timeAgo,
                      style: AppTypography.labelSmall.copyWith(
                        color: isUrgent ? AppColors.warning : AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (isUrgent) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Icon(
                      Icons.priority_high_rounded,
                      size: 16,
                      color: AppColors.warning,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeBadge(CareType type) {
    Color bgColor;
    Color textColor;
    IconData icon;
    String label;

    switch (type) {
      case CareType.vaccination:
        bgColor = AppColors.infoContainer;
        textColor = AppColors.info;
        icon = Icons.vaccines_rounded;
        label = 'Vaccine';
        break;
      case CareType.checkup:
        bgColor = AppColors.successContainer;
        textColor = AppColors.success;
        icon = Icons.medical_services_rounded;
        label = 'Checkup';
        break;
      case CareType.grooming:
        bgColor = AppColors.primaryContainer;
        textColor = AppColors.primary;
        icon = Icons.content_cut_rounded;
        label = 'Grooming';
        break;
      case CareType.medication:
        bgColor = AppColors.warningContainer;
        textColor = AppColors.warning;
        icon = Icons.medication_rounded;
        label = 'Medication';
        break;
      default:
        bgColor = AppColors.surfaceVariant;
        textColor = AppColors.textSecondary;
        icon = Icons.event_note_rounded;
        label = 'Care';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: textColor),
          const SizedBox(width: 3),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDate = DateTime(date.year, date.month, date.day);
    final diff = targetDate.difference(today).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    if (diff > 0 && diff <= 7) return 'In $diff days';
    if (diff < 0 && diff >= -7) return '${diff.abs()} days ago';

    return DateFormat('MMM d, yyyy').format(date);
  }
}
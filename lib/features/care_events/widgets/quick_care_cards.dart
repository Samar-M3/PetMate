import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class QuickCareCards extends StatelessWidget {
  final int upcomingCount;
  final String? nextVaccineDate;
  final VoidCallback onMyAppointmentsTap;
  final VoidCallback onHealthRecordsTap;

  const QuickCareCards({
    super.key,
    required this.upcomingCount,
    this.nextVaccineDate,
    required this.onMyAppointmentsTap,
    required this.onHealthRecordsTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionTile(
            icon: Icons.calendar_today_outlined,
            title: 'My bookings',
            subtitle: upcomingCount == 0
                ? 'No upcoming visits'
                : '$upcomingCount upcoming',
            highlightSubtitle: upcomingCount > 0,
            onTap: onMyAppointmentsTap,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionTile(
            icon: Icons.vaccines_outlined,
            title: 'Health records',
            subtitle: nextVaccineDate == null
                ? 'Up to date'
                : 'Due $nextVaccineDate',
            highlightSubtitle: nextVaccineDate != null,
            onTap: onHealthRecordsTap,
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool highlightSubtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.highlightSubtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.inputFill,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      icon,
                      color: AppColors.primaryDark,
                      size: 18,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: highlightSubtitle ? FontWeight.w500 : FontWeight.w400,
                  color: highlightSubtitle
                      ? AppColors.primaryDark
                      : AppColors.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

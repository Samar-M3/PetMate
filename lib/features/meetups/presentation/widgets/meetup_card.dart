import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../domain/entities/meetup_entities.dart';

class MeetupStatusStyle {
  final Color textColor;
  final Color bgColor;

  const MeetupStatusStyle({required this.textColor, required this.bgColor});
}

MeetupStatusStyle styleForMeetupStatus(MeetupStatus status) {
  switch (status) {
    case MeetupStatus.confirmed:
      return MeetupStatusStyle(
        textColor: AppColors.success,
        bgColor: AppColors.success.withValues(alpha: 0.12),
      );
    case MeetupStatus.pending:
      return MeetupStatusStyle(
        textColor: AppColors.warning,
        bgColor: AppColors.warning.withValues(alpha: 0.14),
      );
    case MeetupStatus.rescheduleRequested:
      return MeetupStatusStyle(
        textColor: AppColors.terracottaDark,
        bgColor: AppColors.terracotta.withValues(alpha: 0.14),
      );
    case MeetupStatus.completed:
      return MeetupStatusStyle(
        textColor: AppColors.primaryDark,
        bgColor: AppColors.primary.withValues(alpha: 0.14),
      );
    case MeetupStatus.declined:
    case MeetupStatus.cancelled:
    case MeetupStatus.noShow:
      return MeetupStatusStyle(
        textColor: AppColors.textSecondary,
        bgColor: AppColors.border.withValues(alpha: 0.55),
      );
  }
}

IconData iconForMeetupType(MeetupType type) {
  switch (type) {
    case MeetupType.social:
      return Icons.pets_rounded;
    case MeetupType.compatibility:
      return Icons.favorite_outline_rounded;
    case MeetupType.breeding:
      return Icons.diversity_1_rounded;
  }
}

class MeetupCard extends StatelessWidget {
  final MeetupModel meetup;
  final VoidCallback onTap;

  const MeetupCard({
    super.key,
    required this.meetup,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final myPet = meetup.myParticipant?.pet;
    final otherPet = meetup.otherParticipant?.pet;
    final otherOwnerName = meetup.otherParticipant?.ownerName ?? 'Matched Owner';
    final statusStyle = styleForMeetupStatus(meetup.status);
    final dateStr = DateFormat('EEE, MMM d • h:mm a').format(meetup.scheduledAt);
    final needsAction = meetup.needsMyResponse || meetup.canReportAttendance;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: needsAction
                    ? AppColors.terracotta.withValues(alpha: 0.45)
                    : AppColors.border.withValues(alpha: 0.8),
                width: needsAction ? 1.3 : 0.9,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: Type chip + Status pill
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.11),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            iconForMeetupType(meetup.type),
                            size: 13,
                            color: AppColors.primaryDark,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            meetup.type.title,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusStyle.bgColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        meetup.status.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: statusStyle.textColor,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Pet pair row
                Row(
                  children: [
                    SizedBox(
                      width: 68,
                      height: 44,
                      child: Stack(
                        children: [
                          AppNetworkImage(
                            imageUrl: myPet?.imageUrl,
                            width: 42,
                            height: 42,
                            shape: BoxShape.circle,
                            fallbackInitials: myPet?.name ?? 'Y',
                          ),
                          Positioned(
                            left: 26,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              child: AppNetworkImage(
                                imageUrl: otherPet?.imageUrl,
                                width: 40,
                                height: 40,
                                shape: BoxShape.circle,
                                fallbackInitials: otherPet?.name ?? 'M',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${myPet?.name ?? 'Your Pet'} ↔ ${otherPet?.name ?? 'Matched Pet'}',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'With $otherOwnerName',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 10),

                // Date, Time & Location
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        dateStr,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: AppColors.terracotta,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        meetup.location,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                if (meetup.needsMyResponse || meetup.canReportAttendance) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.terracotta.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.touch_app_rounded,
                          size: 15,
                          color: AppColors.terracottaDark,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            meetup.canReportAttendance
                                ? 'Meetup time passed — tap to confirm attendance'
                                : 'Response needed — tap to Accept, Reschedule, or Decline',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.terracottaDark,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.terracottaDark,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

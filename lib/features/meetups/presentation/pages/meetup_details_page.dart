import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../domain/entities/meetup_entities.dart';
import '../providers/meetup_provider.dart';
import '../widgets/meetup_card.dart';

class MeetupDetailsPage extends ConsumerStatefulWidget {
  final String meetupId;

  const MeetupDetailsPage({super.key, required this.meetupId});

  @override
  ConsumerState<MeetupDetailsPage> createState() => _MeetupDetailsPageState();
}

class _MeetupDetailsPageState extends ConsumerState<MeetupDetailsPage> {
  bool _isActionLoading = false;

  Future<void> _runAction(
    Future<void> Function() action, {
    String? successMessage,
  }) async {
    if (_isActionLoading) return;
    setState(() => _isActionLoading = true);
    try {
      await action();
      if (!mounted) return;
      if (successMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMessage),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isActionLoading = false);
      }
    }
  }

  Future<void> _showRescheduleSheet(MeetupModel meetup) async {
    final initialDate = meetup.scheduledAt.isAfter(DateTime.now())
        ? meetup.scheduledAt
        : DateTime.now().add(const Duration(days: 1));
    DateTime pickedDate = DateTime(
      initialDate.year,
      initialDate.month,
      initialDate.day,
    );
    TimeOfDay pickedTime = TimeOfDay.fromDateTime(initialDate);
    final locationCtrl = TextEditingController(text: meetup.location);
    final detailsCtrl = TextEditingController(
      text: meetup.locationDetails ?? '',
    );
    final reasonCtrl = TextEditingController();

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Suggest Another Date',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Propose a revised date, time, or location. The meetup stays pending until accepted.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final today = DateTime.now();
                              final d = await showDatePicker(
                                context: ctx,
                                initialDate: pickedDate,
                                firstDate: DateTime(
                                  today.year,
                                  today.month,
                                  today.day,
                                ),
                                lastDate: today.add(const Duration(days: 365)),
                              );
                              if (d != null) {
                                setModalState(() => pickedDate = d);
                              }
                            },
                            icon: const Icon(Icons.calendar_today_rounded, size: 16),
                            label: Text(
                              DateFormat('MMM d, y').format(pickedDate),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final t = await showTimePicker(
                                context: ctx,
                                initialTime: pickedTime,
                              );
                              if (t != null) {
                                setModalState(() => pickedTime = t);
                              }
                            },
                            icon: const Icon(Icons.access_time_rounded, size: 16),
                            label: Text(pickedTime.format(ctx)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: locationCtrl,
                      decoration: InputDecoration(
                        labelText: 'Location (optional change)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: detailsCtrl,
                      decoration: InputDecoration(
                        labelText: 'Location details (optional)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: reasonCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Reason (optional)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          final combined = DateTime(
                            pickedDate.year,
                            pickedDate.month,
                            pickedDate.day,
                            pickedTime.hour,
                            pickedTime.minute,
                          );
                          if (!combined.isAfter(DateTime.now())) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please pick a date and time in the future.',
                                ),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }
                          Navigator.pop(ctx, true);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Send Reschedule Proposal',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (submitted == true && mounted) {
      final combined = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
      await _runAction(
        () => ref
            .read(meetupsProvider.notifier)
            .proposeReschedule(
              meetup.id,
              scheduledAt: combined,
              location: locationCtrl.text.trim(),
              locationDetails: detailsCtrl.text.trim(),
              reason: reasonCtrl.text.trim(),
            ),
        successMessage: 'Reschedule proposal sent!',
      );
    }

    locationCtrl.dispose();
    detailsCtrl.dispose();
    reasonCtrl.dispose();
  }

  Future<void> _confirmCancel(MeetupModel meetup) async {
    final reasonCtrl = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Cancel Meetup?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Are you sure you want to cancel this meetup? The other owner will be notified.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                hintText: 'Optional cancellation reason',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Meetup'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel Meetup'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await _runAction(
        () => ref
            .read(meetupsProvider.notifier)
            .cancelMeetup(meetup.id, reason: reasonCtrl.text.trim()),
        successMessage: 'Meetup cancelled.',
      );
    }
    reasonCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final meetupAsync = ref.watch(meetupByIdProvider(widget.meetupId));

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              context.go('/');
            }
          },
        ),
        title: const Text(
          'Meetup Details',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: meetupAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Could not load meetup: $err',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () =>
                      ref.invalidate(meetupByIdProvider(widget.meetupId)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (meetup) => _buildContent(meetup),
      ),
    );
  }

  Widget _buildContent(MeetupModel meetup) {
    final statusStyle = styleForMeetupStatus(meetup.status);
    final dateStr = DateFormat('EEEE, MMM d, y').format(meetup.scheduledAt);
    final timeStr = DateFormat('h:mm a').format(meetup.scheduledAt);
    final myPart = meetup.myParticipant;
    final otherPart = meetup.otherParticipant;
    final activeProposal = meetup.activeProposal;

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
          children: [
            // Status + Type Header Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        iconForMeetupType(meetup.type),
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          meetup.type.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusStyle.bgColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          meetup.status.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: statusStyle.textColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (myPart != null)
                        Expanded(
                          child: _ParticipantCard(
                            label: 'Your Pet',
                            participant: myPart,
                          ),
                        ),
                      const SizedBox(width: 10),
                      if (otherPart != null)
                        Expanded(
                          child: _ParticipantCard(
                            label: 'Matched Pet',
                            participant: otherPart,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Active Reschedule Banner if RESCHEDULE_REQUESTED
            if (meetup.status == MeetupStatus.rescheduleRequested &&
                activeProposal != null)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.terracotta.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.terracotta.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Proposed New Time by ${activeProposal.proposedByName}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.terracottaDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      DateFormat(
                        'EEE, MMM d, y • h:mm a',
                      ).format(activeProposal.proposedScheduledAt),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      activeProposal.proposedLocation,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (activeProposal.reason != null &&
                        activeProposal.reason!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Reason: ${activeProposal.reason}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontStyle: FontStyle.italic,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

            // Schedule & Location Details Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailRow(
                    icon: Icons.calendar_today_rounded,
                    iconColor: AppColors.primary,
                    label: 'Date',
                    value: dateStr,
                  ),
                  const SizedBox(height: 12),
                  _DetailRow(
                    icon: Icons.access_time_rounded,
                    iconColor: AppColors.primary,
                    label: 'Time (Local)',
                    value: timeStr,
                  ),
                  const SizedBox(height: 12),
                  _DetailRow(
                    icon: Icons.location_on_outlined,
                    iconColor: AppColors.terracotta,
                    label: 'Location',
                    value: meetup.location,
                  ),
                  if (meetup.locationDetails != null &&
                      meetup.locationDetails!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _DetailRow(
                      icon: Icons.explore_outlined,
                      iconColor: AppColors.textSecondary,
                      label: 'Location Notes',
                      value: meetup.locationDetails!,
                    ),
                  ],
                  if (meetup.notes != null && meetup.notes!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _DetailRow(
                      icon: Icons.notes_rounded,
                      iconColor: AppColors.textSecondary,
                      label: 'Additional Notes',
                      value: meetup.notes!,
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Action Buttons
            if (meetup.status == MeetupStatus.pending &&
                meetup.needsMyResponse) ...[
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => _runAction(
                    () => ref
                        .read(meetupsProvider.notifier)
                        .respondToMeetup(meetup.id, action: 'ACCEPT'),
                    successMessage: 'Meetup confirmed!',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text(
                    'Accept Meetup',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showRescheduleSheet(meetup),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                      label: const Text('Suggest Another Date'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _runAction(
                        () => ref
                            .read(meetupsProvider.notifier)
                            .respondToMeetup(meetup.id, action: 'DECLINE'),
                        successMessage: 'Meetup declined.',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Decline'),
                    ),
                  ),
                ],
              ),
            ],

            if (meetup.status == MeetupStatus.rescheduleRequested &&
                meetup.needsMyResponse &&
                activeProposal != null) ...[
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => _runAction(
                    () => ref
                        .read(meetupsProvider.notifier)
                        .respondToReschedule(
                          meetup.id,
                          action: 'ACCEPT',
                          proposalId: activeProposal.id,
                        ),
                    successMessage: 'Reschedule accepted and meetup confirmed!',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text(
                    'Accept New Date',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showRescheduleSheet(meetup),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                      label: const Text('Suggest Another Date'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _runAction(
                        () => ref
                            .read(meetupsProvider.notifier)
                            .respondToReschedule(
                              meetup.id,
                              action: 'DECLINE',
                              proposalId: activeProposal.id,
                            ),
                        successMessage: 'Reschedule declined.',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Decline'),
                    ),
                  ),
                ],
              ),
            ],

            // Post-meetup Attendance Confirmation
            if (meetup.canReportAttendance) ...[
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Did this meetup happen?',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Confirm attendance once the meetup is complete.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _runAction(
                              () => ref
                                  .read(meetupsProvider.notifier)
                                  .reportAttendance(
                                    meetup.id,
                                    status: 'ATTENDED',
                                  ),
                              successMessage: 'Attendance confirmed!',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.success,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.check_rounded, size: 18),
                            label: const Text('We Attended'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _runAction(
                              () => ref
                                  .read(meetupsProvider.notifier)
                                  .reportAttendance(
                                    meetup.id,
                                    status: 'NO_SHOW',
                                  ),
                              successMessage: 'No-show recorded.',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                              side: const BorderSide(color: AppColors.error),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.person_off_rounded, size: 18),
                            label: const Text('No Show'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            // Chat & Manage Actions
            const SizedBox(height: 6),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => context.push('/chat/${meetup.matchId}'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                label: Text(
                  'Chat with ${otherPart?.ownerName ?? 'Matched Owner'}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),

            if (meetup.status == MeetupStatus.confirmed &&
                !meetup.isPastScheduledTime) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showRescheduleSheet(meetup),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                      label: const Text('Reschedule'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _confirmCancel(meetup),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: const Text('Cancel Meetup'),
                    ),
                  ),
                ],
              ),
            ] else if (meetup.canCancel && !meetup.needsMyResponse) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () => _confirmCancel(meetup),
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                icon: const Icon(Icons.cancel_outlined, size: 18),
                label: const Text('Cancel Invitation'),
              ),
            ],

            // Proposal History
            if (meetup.proposals.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text(
                'Reschedule History',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              ...meetup.proposals.map(
                (p) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${p.proposedByName} • ${DateFormat('MMM d, h:mm a').format(p.proposedScheduledAt)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              p.proposedLocation,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        p.status.apiValue,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),

        if (_isActionLoading)
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.18),
              child: const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
          ),
      ],
    );
  }
}

class _ParticipantCard extends StatelessWidget {
  final String label;
  final MeetupParticipantModel participant;

  const _ParticipantCard({required this.label, required this.participant});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          AppNetworkImage(
            imageUrl: participant.pet.imageUrl,
            width: 52,
            height: 52,
            shape: BoxShape.circle,
            fallbackInitials: participant.pet.name,
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
          ),
          Text(
            participant.pet.name,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            participant.ownerName,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

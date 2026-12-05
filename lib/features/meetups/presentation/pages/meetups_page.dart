import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/meetup_entities.dart';
import '../providers/meetup_provider.dart';
import '../widgets/meetup_card.dart';

class MeetupsPage extends ConsumerWidget {
  const MeetupsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meetupsAsync = ref.watch(meetupsProvider);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Meetups',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.3,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Plan & confirm playdates with matches',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          ref.read(meetupsProvider.notifier).refresh(),
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: AppColors.primaryDark,
                      ),
                      tooltip: 'Refresh meetups',
                    ),
                  ],
                ),
              ),

              // Tabs
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: TabBar(
                  isScrollable: false,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  indicator: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  indicatorPadding: const EdgeInsets.all(4),
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColors.textSecondary,
                  labelStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  tabs: const [
                    Tab(text: 'Upcoming'),
                    Tab(text: 'Requests'),
                    Tab(text: 'Completed'),
                    Tab(text: 'History'),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Body
              Expanded(
                child: meetupsAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                  error: (err, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            size: 44,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Unable to load meetups: $err',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () =>
                                ref.read(meetupsProvider.notifier).refresh(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (meetups) {
                    final upcoming = meetups
                        .where((m) => m.isUpcoming)
                        .toList();
                    final requests = meetups
                        .where((m) => m.isInRequests)
                        .toList()
                      ..sort((a, b) {
                        // Incoming responses first
                        if (a.needsMyResponse != b.needsMyResponse) {
                          return a.needsMyResponse ? -1 : 1;
                        }
                        return a.scheduledAt.compareTo(b.scheduledAt);
                      });
                    final completed = meetups
                        .where((m) => m.isCompleted)
                        .toList();
                    final history = meetups
                        .where((m) => m.isHistory)
                        .toList();

                    return TabBarView(
                      children: [
                        _MeetupListTab(
                          items: upcoming,
                          emptyIcon: Icons.event_available_rounded,
                          emptyTitle: 'No Upcoming Meetups',
                          emptySubtitle:
                              'Open a matched chat and tap "Schedule a Meetup" to plan a meeting.',
                          onRefresh: () =>
                              ref.read(meetupsProvider.notifier).refresh(),
                        ),
                        _MeetupListTab(
                          items: requests,
                          emptyIcon: Icons.mark_email_unread_outlined,
                          emptyTitle: 'No Pending Requests',
                          emptySubtitle:
                              'Incoming invitations, outgoing invites, and reschedule proposals will appear here.',
                          onRefresh: () =>
                              ref.read(meetupsProvider.notifier).refresh(),
                        ),
                        _MeetupListTab(
                          items: completed,
                          emptyIcon: Icons.verified_outlined,
                          emptyTitle: 'No Completed Meetups',
                          emptySubtitle:
                              'Meetups where both owners confirm attendance will appear here.',
                          onRefresh: () =>
                              ref.read(meetupsProvider.notifier).refresh(),
                        ),
                        _MeetupListTab(
                          items: history,
                          emptyIcon: Icons.history_rounded,
                          emptyTitle: 'No Past History',
                          emptySubtitle:
                              'Declined, cancelled, and no-show meetup records are kept here.',
                          onRefresh: () =>
                              ref.read(meetupsProvider.notifier).refresh(),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MeetupListTab extends StatelessWidget {
  final List<MeetupModel> items;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptySubtitle;
  final Future<void> Function() onRefresh;

  const _MeetupListTab({
    required this.items,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: 360,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 36),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.10),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          emptyIcon,
                          size: 32,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        emptyTitle,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        emptySubtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final meetup = items[index];
          return MeetupCard(
            meetup: meetup,
            onTap: () => context.push('/meetups/${meetup.id}'),
          );
        },
      ),
    );
  }
}

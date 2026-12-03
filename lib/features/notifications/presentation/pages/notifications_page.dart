import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/models/app_notification_model.dart';
import '../../../../core/services/in_app_notification_service.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../care_events/screens/appointments/my_appointments_screen.dart';
import '../../../care_events/screens/events_home_screen.dart';

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(inAppNotificationsProvider);
    final notifications = state.notifications
        .where((n) => n.category != 'messages' && n.type != 'chat_message')
        .toList();
    final unreadCount = notifications.where((n) => !n.isRead).length;

    final unreadItems = notifications.where((n) => !n.isRead).toList();
    final earlierItems = notifications.where((n) => n.isRead).toList();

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
        title: Row(
          children: [
            const Text(
              'Notifications',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (unreadCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.terracotta,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$unreadCount',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: () {
                ref.read(inAppNotificationsProvider.notifier).markAllAsRead();
              },
              child: const Text(
                'Mark all read',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
        ],
      ),
      body: notifications.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => ref
                  .read(inAppNotificationsProvider.notifier)
                  .syncPendingOnResume(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                children: [
                  if (unreadItems.isNotEmpty) ...[
                    const _SectionHeader(title: 'New'),
                    ...unreadItems.map(
                      (notif) => _NotificationTile(
                        notification: notif,
                        onTap: () => _handleNotificationTap(context, ref, notif),
                      ),
                    ),
                  ],
                  if (earlierItems.isNotEmpty) ...[
                    if (unreadItems.isNotEmpty) const SizedBox(height: 8),
                    _SectionHeader(
                      title: unreadItems.isNotEmpty ? 'Earlier' : 'Recent',
                    ),
                    ...earlierItems.map(
                      (notif) => _NotificationTile(
                        notification: notif,
                        onTap: () => _handleNotificationTap(context, ref, notif),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  void _handleNotificationTap(
    BuildContext context,
    WidgetRef ref,
    AppNotification notif,
  ) {
    if (!notif.isRead) {
      ref.read(inAppNotificationsProvider.notifier).markAsRead(notif.id);
    }

    final route = notif.route ?? notif.data['route'];
    final type = notif.type;
    final category = notif.category;

    // 1. Appointment notifications -> MyAppointmentsScreen
    if (type == 'appointment_status' ||
        type.startsWith('appointment') ||
        (route != null && route.startsWith('/appointments'))) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MyAppointmentsScreen()),
      );
      return;
    }

    // 2. Event notifications -> EventsHomeScreen
    if (type == 'event_reminder' ||
        (route != null && route.startsWith('/events'))) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Scaffold(
            backgroundColor: AppColors.cream,
            appBar: AppBar(
              backgroundColor: AppColors.cream,
              elevation: 0,
              title: const Text('Events'),
            ),
            body: const EventsHomeScreen(),
          ),
        ),
      );
      return;
    }

    // 3. Explicit GoRouter routes (e.g. /chat/:matchId, /requests, /shop/orders/:id, /seller, /vet)
    if (route != null && route.isNotEmpty) {
      context.push(route);
      return;
    }

    // 4. Fallbacks by category / data
    if (category == 'requests' || category == 'matches') {
      final matchId = notif.data['matchId'];
      if (category == 'matches' && matchId != null && matchId.isNotEmpty) {
        context.push('/chat/$matchId');
      } else {
        context.push('/requests');
      }
      return;
    }

    if (category == 'orders') {
      final orderId = notif.data['orderId'];
      if (orderId != null && orderId.isNotEmpty) {
        context.push('/shop/orders/$orderId');
      } else {
        context.push('/shop/orders');
      }
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                size: 38,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No Notifications Yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'When you receive match requests, pet matches, vet appointment updates, or order alerts, they will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _NotificationVisuals {
  final IconData icon;
  final Color accentColor;
  final Color backgroundColor;
  final String label;

  const _NotificationVisuals({
    required this.icon,
    required this.accentColor,
    required this.backgroundColor,
    required this.label,
  });
}

class _NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _NotificationTile({
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isUnread = !notification.isRead;
    final visuals = _visualsFor(notification);
    final avatarUrl = notification.data['senderAvatar'];
    final hasAvatar =
        avatarUrl != null &&
        avatarUrl.trim().isNotEmpty &&
        avatarUrl.trim().startsWith('http');

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isUnread
            ? Colors.white
            : Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isUnread
                    ? visuals.accentColor.withValues(alpha: 0.30)
                    : AppColors.border.withValues(alpha: 0.65),
                width: isUnread ? 1.2 : 0.8,
              ),
              boxShadow: isUnread
                  ? [
                      BoxShadow(
                        color: visuals.accentColor.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLeadingAvatar(visuals, hasAvatar ? avatarUrl : null),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: visuals.backgroundColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              visuals.label,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: visuals.accentColor,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            _formatTimeAgo(notification.createdAt),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: isUnread
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                              color: isUnread
                                  ? visuals.accentColor
                                  : AppColors.textMuted,
                            ),
                          ),
                          if (isUnread) ...[
                            const SizedBox(width: 6),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: visuals.accentColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        notification.title,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight:
                              isUnread ? FontWeight.w700 : FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (notification.body.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          notification.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.38,
                            color: isUnread
                                ? AppColors.textPrimary.withValues(alpha: 0.85)
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLeadingAvatar(_NotificationVisuals visuals, String? avatarUrl) {
    if (avatarUrl == null) {
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: visuals.backgroundColor,
          shape: BoxShape.circle,
        ),
        child: Icon(visuals.icon, color: visuals.accentColor, size: 24),
      );
    }

    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AppNetworkImage(
            imageUrl: avatarUrl,
            width: 48,
            height: 48,
            shape: BoxShape.circle,
            fallbackIcon: visuals.icon,
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: visuals.accentColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.8),
              ),
              child: Icon(visuals.icon, color: Colors.white, size: 11),
            ),
          ),
        ],
      ),
    );
  }

  _NotificationVisuals _visualsFor(AppNotification n) {
    if (n.category == 'meetups' || n.type.startsWith('meetup_')) {
      return _NotificationVisuals(
        icon: Icons.calendar_month_rounded,
        accentColor: AppColors.primaryDark,
        backgroundColor: AppColors.primary.withValues(alpha: 0.14),
        label: 'Meetup',
      );
    }
    if (n.type == 'appointment_status' || n.type.startsWith('appointment')) {
      return _NotificationVisuals(
        icon: Icons.medical_services_rounded,
        accentColor: AppColors.primaryDark,
        backgroundColor: AppColors.primary.withValues(alpha: 0.14),
        label: 'Vet Care',
      );
    }
    if (n.type == 'event_reminder') {
      return _NotificationVisuals(
        icon: Icons.event_available_rounded,
        accentColor: AppColors.terracotta,
        backgroundColor: AppColors.terracotta.withValues(alpha: 0.14),
        label: 'Event',
      );
    }
    if (n.type == 'application_status') {
      return _NotificationVisuals(
        icon: Icons.verified_rounded,
        accentColor: AppColors.success,
        backgroundColor: AppColors.success.withValues(alpha: 0.14),
        label: 'Account',
      );
    }
    if (n.type == 'match_created' || n.category == 'matches') {
      return _NotificationVisuals(
        icon: Icons.pets_rounded,
        accentColor: AppColors.terracotta,
        backgroundColor: AppColors.terracotta.withValues(alpha: 0.14),
        label: 'Match',
      );
    }
    if (n.category == 'requests') {
      return _NotificationVisuals(
        icon: Icons.favorite_rounded,
        accentColor: const Color(0xFFE11D48),
        backgroundColor: const Color(0xFFE11D48).withValues(alpha: 0.12),
        label: 'Interest',
      );
    }
    if (n.category == 'orders') {
      return _NotificationVisuals(
        icon: Icons.local_shipping_rounded,
        accentColor: const Color(0xFFD97706),
        backgroundColor: const Color(0xFFD97706).withValues(alpha: 0.14),
        label: 'Order',
      );
    }
    return _NotificationVisuals(
      icon: Icons.notifications_rounded,
      accentColor: AppColors.primary,
      backgroundColor: AppColors.primary.withValues(alpha: 0.14),
      label: 'Update',
    );
  }

  String _formatTimeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${date.day}/${date.month}';
  }
}

import 'package:flutter/material.dart';

import '../theme/admin_colors.dart';

class AdminHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String breadcrumb;
  final VoidCallback onRefresh;
  final VoidCallback? onOpenDrawer;
  final bool showMenuButton;
  final List<Widget>? actions;

  const AdminHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.breadcrumb,
    required this.onRefresh,
    this.onOpenDrawer,
    this.showMenuButton = false,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 480;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: showMenuButton ? 12 : 24,
        vertical: showMenuButton ? 12 : 16,
      ),
      decoration: const BoxDecoration(
        color: AdminColors.surface,
        border: Border(
          bottom: BorderSide(color: AdminColors.border, width: 1.0),
        ),
      ),
      child: Row(
        children: [
          // Mobile Menu Drawer Button
          if (showMenuButton) ...[
            IconButton(
              icon: const Icon(
                Icons.menu_rounded,
                color: AdminColors.textPrimary,
              ),
              tooltip: 'Open navigation',
              onPressed: onOpenDrawer,
            ),
            const SizedBox(width: 4),
          ],

          // Title & Breadcrumb Area
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  breadcrumb,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AdminColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isCompact ? 17 : 20,
                    fontWeight: FontWeight.w700,
                    color: AdminColors.textPrimary,
                    letterSpacing: -0.4,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AdminColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Actions on the Right
          ...?actions,
          const SizedBox(width: 8),

          // Live System Badge
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 8 : 10,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: AdminColors.successLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AdminColors.success.withValues(alpha: 0.4),
                width: 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.circle, size: 7, color: AdminColors.success),
                if (!isCompact) ...[
                  const SizedBox(width: 5),
                  const Text(
                    'Connected',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AdminColors.success,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),

          // Refresh Button
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: AdminColors.textSecondary,
              size: 20,
            ),
            tooltip: 'Refresh data',
            onPressed: onRefresh,
          ),
        ],
      ),
    );
  }
}

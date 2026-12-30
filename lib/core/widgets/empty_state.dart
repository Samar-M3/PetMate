import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'responsive_layout.dart';

/// Comprehensive empty state widget with illustration, message, and actions
class EmptyState extends StatelessWidget {
  final String? title;
  final String? message;
  final IconData? icon;
  final Widget? illustration;
  final List<EmptyStateAction> actions;
  final EmptyStateStyle style;
  final EdgeInsets? padding;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;

  const EmptyState({
    super.key,
    this.title,
    this.message,
    this.icon,
    this.illustration,
    this.actions = const [],
    this.style = EmptyStateStyle.defaultStyle,
    this.padding,
    this.mainAxisAlignment = MainAxisAlignment.center,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  /// Factory for common empty states
  factory EmptyState.noProducts({
    String? searchTerm,
    List<EmptyStateAction>? actions,
    VoidCallback? onResetFilters,
  }) {
    return EmptyState(
      icon: Icons.search_off_rounded,
      title: 'No products found',
      message: searchTerm != null
          ? 'No products match "$searchTerm". Try different keywords or filters.'
          : 'We couldn\'t find any items matching your filters or search keywords.',
      actions: actions ??
          (onResetFilters != null
              ? [
                  EmptyStateAction(
                    label: 'Reset Filters',
                    onPressed: onResetFilters,
                    style: EmptyStateActionStyle.primary,
                  ),
                ]
              : []),
    );
  }

  factory EmptyState.noPets({
    String? title,
    String? message,
    List<EmptyStateAction>? actions,
  }) {
    return EmptyState(
      icon: Icons.pets_rounded,
      title: title ?? 'No pets yet',
      message: message ?? 'Add your first pet to start discovering companions.',
      actions: actions ??
          [
            EmptyStateAction(
              label: 'Add Pet',
              icon: Icons.add_rounded,
              onPressed: () {},
              style: EmptyStateActionStyle.primary,
            ),
          ],
    );
  }

  factory EmptyState.noMatches({
    String? title,
    String? message,
    List<EmptyStateAction>? actions,
  }) {
    return EmptyState(
      icon: Icons.favorite_border_rounded,
      title: title ?? 'No matches yet',
      message: message ?? 'Swipe right on pets you like. When they like you back, it\'s a match!',
      actions: actions ?? const [],
    );
  }

  factory EmptyState.noRequests({
    String? title,
    String? message,
    List<EmptyStateAction>? actions,
  }) {
    return EmptyState(
      icon: Icons.mark_email_unread_rounded,
      title: title ?? 'No requests',
      message: message ?? 'When someone likes your pet, their request will appear here.',
      actions: actions ?? const [],
    );
  }

  factory EmptyState.noChats({
    String? title,
    String? message,
    List<EmptyStateAction>? actions,
  }) {
    return EmptyState(
      icon: Icons.chat_bubble_outline_rounded,
      title: title ?? 'No conversations',
      message: message ?? 'Start swiping to find matches and chat with other pet owners.',
      actions: actions ?? const [],
    );
  }

  factory EmptyState.noNotifications({
    String? title,
    String? message,
    List<EmptyStateAction>? actions,
  }) {
    return EmptyState(
      icon: Icons.notifications_none_rounded,
      title: title ?? 'No notifications',
      message: message ?? 'When something happens, you\'ll see it here.',
      actions: actions ?? const [],
    );
  }

  factory EmptyState.noSearchResults({
    required String searchTerm,
    List<EmptyStateAction>? actions,
  }) {
    return EmptyState(
      icon: Icons.search_off_rounded,
      title: 'No results for "$searchTerm"',
      message: 'Try different keywords or check your spelling.',
      actions: actions ?? const [],
    );
  }

  factory EmptyState.error({
    required String message,
    List<EmptyStateAction>? actions,
    VoidCallback? onRetry,
  }) {
    return EmptyState(
      icon: Icons.cloud_off_rounded,
      title: 'Something went wrong',
      message: message,
      style: EmptyStateStyle.errorStyle,
      actions: actions ??
          (onRetry != null
              ? [
                  EmptyStateAction(
                    label: 'Try Again',
                    icon: Icons.refresh_rounded,
                    onPressed: onRetry,
                    style: EmptyStateActionStyle.primary,
                  ),
                ]
              : []),
    );
  }

  factory EmptyState.offline({
    List<EmptyStateAction>? actions,
    VoidCallback? onRetry,
  }) {
    return EmptyState(
      icon: Icons.wifi_off_rounded,
      title: 'You\'re offline',
      message: 'Check your connection and try again.',
      style: EmptyStateStyle.errorStyle,
      actions: actions ??
          (onRetry != null
              ? [
                  EmptyStateAction(
                    label: 'Retry',
                    icon: Icons.refresh_rounded,
                    onPressed: onRetry,
                    style: EmptyStateActionStyle.primary,
                  ),
                ]
              : []),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isError = style == EmptyStateStyle.errorStyle;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: padding ?? const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: mainAxisAlignment,
                crossAxisAlignment: crossAxisAlignment,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Illustration or Icon
                  if (illustration != null)
                    illustration!
                  else if (icon != null)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: isError
                            ? theme.colorScheme.errorContainer
                            : AppColors.creamDark,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        size: 48,
                        color: isError
                            ? theme.colorScheme.onErrorContainer
                            : AppColors.textMuted,
                      ),
                    ),

                  const SizedBox(height: 24),

                  // Title
                  if (title != null)
                    Text(
                      title!,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isError
                            ? theme.colorScheme.error
                            : AppColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),

                  const SizedBox(height: 12),

                  // Message
                  if (message != null)
                    Text(
                      message!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),

                  // Actions
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    ResponsiveFlex(
                      mobileColumn: true,
                      tabletColumn: actions.length > 2,
                      spacing: 12,
                      children: actions.map((action) => action.build(context)).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Action button for empty state
class EmptyStateAction {
  final String label;
  final IconData? icon;
  final VoidCallback onPressed;
  final EmptyStateActionStyle style;
  final bool isFullWidth;

  const EmptyStateAction({
    required this.label,
    this.icon,
    required this.onPressed,
    this.style = EmptyStateActionStyle.primary,
    this.isFullWidth = false,
  });

  Widget build(BuildContext context) {
    Widget button;
    switch (style) {
      case EmptyStateActionStyle.primary:
        button = ElevatedButton.icon(
          onPressed: onPressed,
          icon: icon != null ? Icon(icon, size: 18) : const SizedBox.shrink(),
          label: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
        );
        break;
      case EmptyStateActionStyle.secondary:
        button = OutlinedButton.icon(
          onPressed: onPressed,
          icon: icon != null ? Icon(icon, size: 18) : const SizedBox.shrink(),
          label: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            side: const BorderSide(color: AppColors.primary, width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        break;
      case EmptyStateActionStyle.tertiary:
        button = TextButton.icon(
          onPressed: onPressed,
          icon: icon != null ? Icon(icon, size: 18) : const SizedBox.shrink(),
          label: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        );
        break;
    }

    return button;
  }
}

enum EmptyStateActionStyle { primary, secondary, tertiary }

/// Predefined empty state styles
class EmptyStateStyle {
  final Color? backgroundColor;
  final Color? iconColor;
  final Color? titleColor;
  final Color? messageColor;

  const EmptyStateStyle({
    this.backgroundColor,
    this.iconColor,
    this.titleColor,
    this.messageColor,
  });

  static const EmptyStateStyle defaultStyle = EmptyStateStyle();
  static const EmptyStateStyle errorStyle = EmptyStateStyle(
    iconColor: Colors.red,
    titleColor: Colors.red,
  );
  static const EmptyStateStyle successStyle = EmptyStateStyle(
    iconColor: Colors.green,
    titleColor: Colors.green,
  );
}

/// Specialized empty state for list views (GridView, ListView)
class SliverEmptyState extends StatelessWidget {
  final EmptyState emptyState;
  final double? minHeight;

  const SliverEmptyState({
    super.key,
    required this.emptyState,
    this.minHeight,
  });

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: SizedBox(
        height: minHeight,
        child: emptyState,
      ),
    );
  }
}

/// Empty state for grid views (shows in place of grid items)
class GridEmptyState extends StatelessWidget {
  final EmptyState emptyState;
  final int crossAxisCount;
  final double aspectRatio;

  const GridEmptyState({
    super.key,
    required this.emptyState,
    this.crossAxisCount = 2,
    this.aspectRatio = 0.75,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: aspectRatio,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: 1,
          physics: const NeverScrollableScrollPhysics(),
          itemBuilder: (context, index) => emptyState,
        );
      },
    );
  }
}

/// Empty state with animation
class AnimatedEmptyState extends StatefulWidget {
  final EmptyState emptyState;
  final Duration animationDuration;
  final Curve animationCurve;

  const AnimatedEmptyState({
    super.key,
    required this.emptyState,
    this.animationDuration = const Duration(milliseconds: 600),
    this.animationCurve = Curves.easeOutCubic,
  });

  @override
  State<AnimatedEmptyState> createState() => _AnimatedEmptyStateState();
}

class _AnimatedEmptyStateState extends State<AnimatedEmptyState>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: widget.animationCurve),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: widget.animationCurve));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: widget.emptyState,
      ),
    );
  }
}
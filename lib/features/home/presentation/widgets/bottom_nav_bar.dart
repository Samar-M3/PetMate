import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/widgets/app_network_image.dart';

class PetMateBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final int pendingRequestsCount;
  final int pendingMeetupsCount;
  final String? avatarUrl;
  final String profileInitial;

  /// Key attached to the profile nav item so the switcher overlay can anchor to it.
  final GlobalKey? profileItemKey;

  /// Called after a long press on the Profile button.
  final ValueChanged<Offset>? onProfileLongPressStart;
  final ValueChanged<Offset>? onProfileLongPressMove;
  final ValueChanged<Offset>? onProfileLongPressEnd;
  final VoidCallback? onProfileLongPressCancel;

  const PetMateBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
    this.pendingRequestsCount = 0,
    this.pendingMeetupsCount = 0,
    this.avatarUrl,
    this.profileInitial = 'P',
    this.profileItemKey,
    this.onProfileLongPressStart,
    this.onProfileLongPressMove,
    this.onProfileLongPressEnd,
    this.onProfileLongPressCancel,
  });

  static const Color _deepTeal = Color(0xFF0F5C57);
  static const Color _sageGreen = Color(0xFFE8F0EA);
  static const Color _softCoral = Color(0xFFE16F52);
  static const Color _inactiveGrey = Color(0xFF5D6E68);
  static const Color _pillBorder = Color(0xFFE0E8E2);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: _pillBorder, width: 1.0),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1A2926).withValues(alpha: 0.09),
                    blurRadius: 22,
                    offset: const Offset(0, 6),
                  ),
                  BoxShadow(
                    color: const Color(0xFF1A2926).withValues(alpha: 0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _NavIconItem(
                    icon: Icons.pets_outlined,
                    activeIcon: Icons.pets_rounded,
                    label: 'Discover',
                    isSelected: selectedIndex == 0,
                    onTap: () => onItemSelected(0),
                  ),
                  _NavIconItem(
                    icon: Icons.chat_bubble_outline_rounded,
                    activeIcon: Icons.chat_bubble_rounded,
                    label: 'Chats',
                    isSelected: selectedIndex == 1,
                    badgeCount: pendingRequestsCount,
                    onTap: () => onItemSelected(1),
                  ),
                  _NavIconItem(
                    icon: Icons.calendar_month_outlined,
                    activeIcon: Icons.calendar_month_rounded,
                    label: 'Meetups',
                    isSelected: selectedIndex == 2,
                    badgeCount: pendingMeetupsCount,
                    onTap: () => onItemSelected(2),
                  ),
                  _NavIconItem(
                    icon: Icons.storefront_outlined,
                    activeIcon: Icons.storefront_rounded,
                    label: 'Shop',
                    isSelected: selectedIndex == 3,
                    onTap: () => onItemSelected(3),
                  ),
                  _NavIconItem(
                    icon: Icons.medical_services_outlined,
                    activeIcon: Icons.medical_services_rounded,
                    label: 'Vets',
                    isSelected: selectedIndex == 4,
                    onTap: () => onItemSelected(4),
                  ),
                  Expanded(
                    child: _ProfileNavItem(
                      itemKey: profileItemKey,
                      isSelected: selectedIndex == 5,
                      avatarUrl: avatarUrl,
                      profileInitial: profileInitial,
                      onTap: () => onItemSelected(5),
                      onLongPressStart: onProfileLongPressStart,
                      onLongPressMove: onProfileLongPressMove,
                      onLongPressEnd: onProfileLongPressEnd,
                      onLongPressCancel: onProfileLongPressCancel,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavIconItem extends StatefulWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final int badgeCount;
  final VoidCallback onTap;

  const _NavIconItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  State<_NavIconItem> createState() => _NavIconItemState();
}

class _NavIconItemState extends State<_NavIconItem> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final iconColor = widget.isSelected
        ? PetMateBottomNavBar._deepTeal
        : PetMateBottomNavBar._inactiveGrey;

    return Expanded(
      child: Semantics(
        button: true,
        selected: widget.isSelected,
        label: widget.badgeCount > 0
            ? '${widget.label}, ${widget.badgeCount} unread'
            : widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          onTap: widget.onTap,
          child: SizedBox(
            height: 44,
            child: Center(
              child: AnimatedScale(
                scale: _isPressed ? 0.90 : 1.0,
                duration: const Duration(milliseconds: 110),
                curve: Curves.easeOut,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      width: 44,
                      height: 38,
                      decoration: BoxDecoration(
                        color: widget.isSelected
                            ? PetMateBottomNavBar._sageGreen
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(19),
                      ),
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          switchInCurve: Curves.easeOut,
                          switchOutCurve: Curves.easeIn,
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: ScaleTransition(
                                scale: Tween<double>(
                                  begin: 0.88,
                                  end: 1.0,
                                ).animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: Icon(
                            widget.isSelected ? widget.activeIcon : widget.icon,
                            key: ValueKey<bool>(widget.isSelected),
                            size: 22,
                            color: iconColor,
                          ),
                        ),
                      ),
                    ),
                    if (widget.badgeCount > 0)
                      Positioned(
                        top: 5,
                        right: 7,
                        child: IgnorePointer(
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: PetMateBottomNavBar._softCoral,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: widget.isSelected
                                    ? PetMateBottomNavBar._sageGreen
                                    : Colors.white,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileNavItem extends StatefulWidget {
  final GlobalKey? itemKey;
  final bool isSelected;
  final String? avatarUrl;
  final String profileInitial;
  final VoidCallback onTap;
  final ValueChanged<Offset>? onLongPressStart;
  final ValueChanged<Offset>? onLongPressMove;
  final ValueChanged<Offset>? onLongPressEnd;
  final VoidCallback? onLongPressCancel;

  const _ProfileNavItem({
    this.itemKey,
    required this.isSelected,
    required this.avatarUrl,
    required this.profileInitial,
    required this.onTap,
    this.onLongPressStart,
    this.onLongPressMove,
    this.onLongPressEnd,
    this.onLongPressCancel,
  });

  @override
  State<_ProfileNavItem> createState() => _ProfileNavItemState();
}

class _ProfileNavItemState extends State<_ProfileNavItem> {
  static const Duration _longPressThreshold = Duration(milliseconds: 250);
  static const double _preLongPressSlop = 24.0;

  Timer? _holdTimer;
  int? _activePointer;
  Offset? _downPosition;
  bool _longPressActive = false;
  bool _isPressed = false;
  bool _slopExceeded = false;

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  void _resetState() {
    _holdTimer?.cancel();
    _holdTimer = null;
    _activePointer = null;
    _downPosition = null;
    _longPressActive = false;
    _slopExceeded = false;
    if (_isPressed && mounted) {
      setState(() => _isPressed = false);
    }
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (_activePointer != null) return;
    _activePointer = event.pointer;
    _downPosition = event.position;
    _longPressActive = false;
    _slopExceeded = false;
    setState(() => _isPressed = true);

    if (widget.onLongPressStart != null) {
      _holdTimer?.cancel();
      _holdTimer = Timer(_longPressThreshold, () {
        if (!mounted || _activePointer == null || _slopExceeded) return;
        _longPressActive = true;
        widget.onLongPressStart?.call(_downPosition ?? event.position);
      });
    }
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (event.pointer != _activePointer) return;

    if (_longPressActive) {
      widget.onLongPressMove?.call(event.position);
      return;
    }

    if (!_slopExceeded && _downPosition != null) {
      if ((event.position - _downPosition!).distance > _preLongPressSlop) {
        _slopExceeded = true;
        _holdTimer?.cancel();
        _holdTimer = null;
        if (_isPressed && mounted) {
          setState(() => _isPressed = false);
        }
      }
    }
  }

  void _handlePointerUp(PointerUpEvent event) {
    if (event.pointer != _activePointer) return;

    if (_longPressActive) {
      widget.onLongPressEnd?.call(event.position);
      _resetState();
      return;
    }

    final shouldTap = !_slopExceeded;
    _resetState();
    if (shouldTap) {
      widget.onTap();
    }
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (event.pointer != _activePointer) return;

    if (_longPressActive) {
      widget.onLongPressCancel?.call();
    }
    _resetState();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: 'Profile',
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _handlePointerDown,
        onPointerMove: _handlePointerMove,
        onPointerUp: _handlePointerUp,
        onPointerCancel: _handlePointerCancel,
        child: SizedBox(
          key: widget.itemKey,
          height: 44,
          child: Center(
            child: AnimatedScale(
              scale: _isPressed && !_longPressActive ? 0.90 : 1.0,
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOut,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                width: 44,
                height: 38,
                decoration: BoxDecoration(
                  color: widget.isSelected
                      ? PetMateBottomNavBar._sageGreen
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(19),
                ),
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: widget.isSelected
                            ? PetMateBottomNavBar._deepTeal
                            : Colors.transparent,
                        width: 2.0,
                      ),
                    ),
                    child: UserAvatar(
                      imageUrl: widget.avatarUrl,
                      radius: 12,
                      initials: widget.profileInitial,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

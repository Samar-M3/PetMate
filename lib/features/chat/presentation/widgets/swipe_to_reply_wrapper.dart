import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';

/// Instagram-style horizontal swipe-to-reply wrapper.
///
/// - Incoming messages (`isOutgoing == false`) swipe right to reply.
/// - Outgoing messages (`isOutgoing == true`) swipe left to reply.
/// - Movement is strictly bounded with smooth rubber-band damping so the
///   message never leaves its layout area or flies across the screen.
/// - Uses [onHorizontalDrag*] so vertical [ListView] scrolling never conflicts.
class SwipeToReplyWrapper extends StatefulWidget {
  final bool enabled;
  final bool isOutgoing;
  final VoidCallback onReply;
  final Widget child;

  /// Horizontal drag distance required to trigger reply on release.
  static const double triggerThreshold = 48.0;

  /// Absolute maximum horizontal translation in logical pixels.
  static const double maxDragOffset = 68.0;

  const SwipeToReplyWrapper({
    super.key,
    required this.enabled,
    required this.isOutgoing,
    required this.onReply,
    required this.child,
  });

  @override
  State<SwipeToReplyWrapper> createState() => _SwipeToReplyWrapperState();
}

class _SwipeToReplyWrapperState extends State<SwipeToReplyWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _resetController;
  Animation<double>? _resetAnimation;

  double _rawDrag = 0.0;
  double _offsetX = 0.0;
  bool _thresholdCrossed = false;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        final anim = _resetAnimation;
        if (anim != null && mounted) {
          setState(() => _offsetX = anim.value);
        }
      });
  }

  @override
  void dispose() {
    _resetController.dispose();
    super.dispose();
  }

  double _applyResistance(double rawSignedDelta) {
    final absRaw = rawSignedDelta.abs();
    const threshold = SwipeToReplyWrapper.triggerThreshold;
    const maxOffset = SwipeToReplyWrapper.maxDragOffset;

    final double damped;
    if (absRaw <= threshold) {
      damped = absRaw;
    } else {
      // Smooth rubber-band damping past the trigger threshold so it never exceeds maxOffset
      final extra = absRaw - threshold;
      final remaining = maxOffset - threshold;
      damped = threshold + remaining * (1 - math.exp(-extra / (remaining * 2)));
    }

    return damped.clamp(0.0, maxOffset) * (widget.isOutgoing ? -1.0 : 1.0);
  }

  void _handleDragStart(DragStartDetails details) {
    if (!widget.enabled) return;
    _resetController.stop();
    _rawDrag = 0.0;
    _thresholdCrossed = false;
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (!widget.enabled) return;

    final delta = details.primaryDelta ?? 0.0;
    // Allow dragging only toward the reply direction (or back toward 0)
    final isOutgoing = widget.isOutgoing;
    if (isOutgoing) {
      _rawDrag = (_rawDrag + delta).clamp(-140.0, 0.0);
    } else {
      _rawDrag = (_rawDrag + delta).clamp(0.0, 140.0);
    }

    final nextOffset = _applyResistance(_rawDrag);
    final reached = nextOffset.abs() >= SwipeToReplyWrapper.triggerThreshold;

    if (reached && !_thresholdCrossed) {
      _thresholdCrossed = true;
      HapticFeedback.lightImpact();
    } else if (!reached && _thresholdCrossed) {
      _thresholdCrossed = false;
    }

    if (nextOffset != _offsetX) {
      setState(() => _offsetX = nextOffset);
    }
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!widget.enabled) return;
    final shouldReply = _thresholdCrossed;
    _animateBack();
    if (shouldReply) {
      widget.onReply();
    }
  }

  void _handleDragCancel() {
    if (!widget.enabled) return;
    _animateBack();
  }

  void _animateBack() {
    final start = _offsetX;
    _rawDrag = 0.0;
    _thresholdCrossed = false;
    if (start == 0.0) return;

    _resetAnimation = Tween<double>(begin: start, end: 0.0).animate(
      CurvedAnimation(parent: _resetController, curve: Curves.easeOutCubic),
    );
    _resetController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return widget.child;
    }

    final progress =
        (_offsetX.abs() / SwipeToReplyWrapper.triggerThreshold).clamp(0.0, 1.0);
    final iconScale = _thresholdCrossed ? 1.12 : (0.55 + 0.45 * progress);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _handleDragStart,
      onHorizontalDragUpdate: _handleDragUpdate,
      onHorizontalDragEnd: _handleDragEnd,
      onHorizontalDragCancel: _handleDragCancel,
      child: Stack(
        alignment: widget.isOutgoing
            ? Alignment.centerRight
            : Alignment.centerLeft,
        children: [
          if (_offsetX.abs() > 1.0)
            Positioned(
              left: widget.isOutgoing ? null : 10,
              right: widget.isOutgoing ? 10 : null,
              child: Opacity(
                opacity: progress,
                child: AnimatedScale(
                  scale: iconScale,
                  duration: const Duration(milliseconds: 90),
                  curve: Curves.easeOutBack,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _thresholdCrossed
                          ? AppColors.primary.withValues(alpha: 0.16)
                          : Colors.black.withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.reply_rounded,
                      size: 19,
                      color: _thresholdCrossed
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          Transform.translate(
            offset: Offset(_offsetX, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}

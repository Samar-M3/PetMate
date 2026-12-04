import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Wraps a root-level screen so the user must press the system back button
/// twice within [exitWindow] to exit the application.
///
/// If [onBackIntercept] is provided and returns `true`, the callback handles
/// the back action (for example, returning to the primary tab) without counting
/// as an exit attempt.
class DoubleBackExitWrapper extends StatefulWidget {
  final Widget child;
  final bool Function()? onBackIntercept;
  final Duration exitWindow;
  final String message;

  const DoubleBackExitWrapper({
    super.key,
    required this.child,
    this.onBackIntercept,
    this.exitWindow = const Duration(seconds: 2),
    this.message = 'Press back again to exit',
  });

  @override
  State<DoubleBackExitWrapper> createState() => _DoubleBackExitWrapperState();
}

class _DoubleBackExitWrapperState extends State<DoubleBackExitWrapper> {
  DateTime? _lastBackPressed;

  @override
  Widget build(BuildContext context) {
    final canPopRoute = Navigator.of(context).canPop();

    return PopScope(
      canPop: canPopRoute,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;

        if (widget.onBackIntercept?.call() == true) {
          _lastBackPressed = null;
          return;
        }

        final now = DateTime.now();
        if (_lastBackPressed != null &&
            now.difference(_lastBackPressed!) <= widget.exitWindow) {
          SystemNavigator.pop();
          return;
        }

        _lastBackPressed = now;
        final messenger = ScaffoldMessenger.maybeOf(context);
        messenger?.hideCurrentSnackBar();
        messenger?.showSnackBar(
          SnackBar(
            content: Text(widget.message),
            duration: widget.exitWindow,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

import 'package:flutter/material.dart';

/// Custom page transitions for smooth navigation
class AppPageTransitions {
  /// Fade + slide up transition (default for most pages)
  static const PageTransitionsBuilder fadeSlideUp = _FadeSlideUpTransitionsBuilder();

  /// Fade only transition (for dialogs, bottom sheets)
  static const PageTransitionsBuilder fadeOnly = _FadeOnlyTransitionsBuilder();

  /// Slide from right (for drill-down navigation)
  static const PageTransitionsBuilder slideFromRight = _SlideFromRightTransitionsBuilder();

  /// Scale + fade (for detail pages)
  static const PageTransitionsBuilder scaleFade = _ScaleFadeTransitionsBuilder();

  /// No animation (for instant switches like tabs)
  static const PageTransitionsBuilder none = _NoTransitionsBuilder();
}

class _FadeSlideUpTransitionsBuilder extends PageTransitionsBuilder {
  const _FadeSlideUpTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.1),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        )),
        child: child,
      ),
    );
  }
}
//class
class _FadeOnlyTransitionsBuilder extends PageTransitionsBuilder {
  const _FadeOnlyTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: Curves.easeOut,
      ),
      child: child,
    );
  }
}

class _SlideFromRightTransitionsBuilder extends PageTransitionsBuilder {
  const _SlideFromRightTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      )),
      child: FadeTransition(
        opacity: animation,
        child: child,
      ),
    );
  }
}

class _ScaleFadeTransitionsBuilder extends PageTransitionsBuilder {
  const _ScaleFadeTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return ScaleTransition(
      scale: Tween<double>(
        begin: 0.95,
        end: 1.0,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      )),
      child: FadeTransition(
        opacity: animation,
        child: child,
      ),
    );
  }
}

class _NoTransitionsBuilder extends PageTransitionsBuilder {
  const _NoTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}

/// Custom route with predefined transitions
class AppPageRoute<T> extends PageRoute<T> {
  AppPageRoute({
    required this.builder,
    this.transitionsBuilder = AppPageTransitions.fadeSlideUp,
    this.transitionDuration = const Duration(milliseconds: 300),
    this.reverseTransitionDuration = const Duration(milliseconds: 250),
    this.opaque = true,
    this.barrierDismissible = false,
    this.barrierColor,
    this.barrierLabel,
    this.maintainState = true,
    super.settings,
  });

  final WidgetBuilder builder;

  final PageTransitionsBuilder transitionsBuilder;

  final Duration transitionDuration;

  final Duration reverseTransitionDuration;

  final bool opaque;

  final bool barrierDismissible;

  final Color? barrierColor;

  final String? barrierLabel;

  final bool maintainState;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation) {
    return builder(context);
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    return transitionsBuilder.buildTransitions<T>(
      this,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}

/// Extension for easy navigation with transitions
extension NavigationExtensions on BuildContext {
  /// Navigate with fade + slide up (default)
  Future<T?> pushFadeSlideUp<T>(Widget page) {
    return Navigator.of(this).push<T>(
      AppPageRoute<T>(
        builder: (_) => page,
        transitionsBuilder: AppPageTransitions.fadeSlideUp,
      ),
    );
  }

  /// Navigate with slide from right (drill down)
  Future<T?> pushSlideRight<T>(Widget page) {
    return Navigator.of(this).push<T>(
      AppPageRoute<T>(
        builder: (_) => page,
        transitionsBuilder: AppPageTransitions.slideFromRight,
      ),
    );
  }

  /// Navigate with scale + fade (detail pages)
  Future<T?> pushScaleFade<T>(Widget page) {
    return Navigator.of(this).push<T>(
      AppPageRoute<T>(
        builder: (_) => page,
        transitionsBuilder: AppPageTransitions.scaleFade,
      ),
    );
  }

  /// Navigate with no animation (tabs, instant)
  Future<T?> pushInstant<T>(Widget page) {
    return Navigator.of(this).push<T>(
      AppPageRoute<T>(
        builder: (_) => page,
        transitionsBuilder: AppPageTransitions.none,
      ),
    );
  }

  /// Replace current route with transition
  Future<T?> replaceWith<T>(Widget page, {Object? result}) {
    return Navigator.of(this).pushReplacement<T, dynamic>(
      AppPageRoute<T>(
        builder: (_) => page,
        transitionsBuilder: AppPageTransitions.fadeSlideUp,
      ),
      result: result,
    );
  }

  /// Push and remove all previous routes
  Future<T?> pushAndRemoveAll<T>(Widget page) {
    return Navigator.of(this).pushAndRemoveUntil<T>(
      AppPageRoute<T>(
        builder: (_) => page,
        transitionsBuilder: AppPageTransitions.fadeSlideUp,
      ),
      (route) => false,
    );
  }
}

/// Hero transition wrapper for shared element transitions
class HeroTransition extends StatelessWidget {
  final String tag;
  final Widget child;
  final HeroPlaceholderBuilder? placeholderBuilder;
  final Duration flightDuration;

  const HeroTransition({
    super.key,
    required this.tag,
    required this.child,
    this.placeholderBuilder,
    this.flightDuration = const Duration(milliseconds: 300),
  });

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: tag,
      flightShuttleBuilder: (
        flightContext,
        animation,
        flightDirection,
        fromHeroContext,
        toHeroContext,
      ) {
        return ScaleTransition(
          scale: animation.drive(Tween(begin: 0.9, end: 1.0).chain(
            CurveTween(curve: Curves.easeOutCubic),
          )),
          child: toHeroContext.widget,
        );
      },
      placeholderBuilder: placeholderBuilder ??
          (BuildContext context, Size size, Widget widget) => Container(
                width: size.width,
                height: size.height,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
      child: child,
    );
  }
}

/// Shared axis transition for list/detail patterns
class SharedAxisTransition extends PageRouteBuilder {
  SharedAxisTransition({
    required Widget page,
    required SharedAxisTransitionType transitionType,
    super.settings,
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionDuration: const Duration(milliseconds: 350),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final axis = transitionType == SharedAxisTransitionType.horizontal
                ? Axis.horizontal
                : Axis.vertical;

            return SharedAxisTransitionWidget(
              animation: animation,
              secondaryAnimation: secondaryAnimation,
              axis: axis,
              child: child,
            );
          },
        );
}

enum SharedAxisTransitionType { horizontal, vertical }

class SharedAxisTransitionWidget extends StatelessWidget {
  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Axis axis;
  final Widget child;

  const SharedAxisTransitionWidget({
    super.key,
    required this.animation,
    required this.secondaryAnimation,
    required this.axis,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Previous page (exiting)
        FadeTransition(
          opacity: secondaryAnimation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: axis == Axis.horizontal
                  ? const Offset(-0.1, 0)
                  : const Offset(0, -0.1),
              end: axis == Axis.horizontal
                  ? const Offset(1.0, 0)
                  : const Offset(0, 1.0),
            ).animate(animation),
            child: const SizedBox.shrink(),
          ),
        ),
        // New page (entering)
        SlideTransition(
          position: Tween<Offset>(
            begin: axis == Axis.horizontal
                ? const Offset(1.0, 0)
                : const Offset(0, 1.0),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          )),
          child: FadeTransition(
            opacity: animation,
            child: child,
          ),
        ),
      ],
    );
  }
}
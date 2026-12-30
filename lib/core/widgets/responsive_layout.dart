import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Breakpoints for responsive design
class AppBreakpoints {
  static const double mobile = 600;
  static const double tablet = 900;
  static const double desktop = 1200;
  static const double largeDesktop = 1600;

  /// Current breakpoint based on width
  static AppBreakpointType getBreakpoint(double width) {
    if (width < mobile) return AppBreakpointType.mobile;
    if (width < tablet) return AppBreakpointType.tablet;
    if (width < desktop) return AppBreakpointType.desktop;
    if (width < largeDesktop) return AppBreakpointType.largeDesktop;
    return AppBreakpointType.xLarge;
  }
}

enum AppBreakpointType { mobile, tablet, desktop, largeDesktop, xLarge }

/// Responsive value getter
class ResponsiveValue<T> {
  final T mobile;
  final T? tablet;
  final T? desktop;
  final T? largeDesktop;
  final T? xLarge;

  const ResponsiveValue({
    required this.mobile,
    this.tablet,
    this.desktop,
    this.largeDesktop,
    this.xLarge,
  });

  T value(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final breakpoint = AppBreakpoints.getBreakpoint(width);

    switch (breakpoint) {
      case AppBreakpointType.xLarge:
        return xLarge ?? desktop ?? tablet ?? mobile;
      case AppBreakpointType.largeDesktop:
        return largeDesktop ?? desktop ?? tablet ?? mobile;
      case AppBreakpointType.desktop:
        return desktop ?? tablet ?? mobile;
      case AppBreakpointType.tablet:
        return tablet ?? mobile;
      case AppBreakpointType.mobile:
        return mobile;
    }
  }
}

/// Extension for easy responsive values
extension ResponsiveExtensions on BuildContext {
  T responsive<T>({
    required T mobile,
    T? tablet,
    T? desktop,
    T? largeDesktop,
    T? xLarge,
  }) {
    return ResponsiveValue<T>(
      mobile: mobile,
      tablet: tablet,
      desktop: desktop,
      largeDesktop: largeDesktop,
      xLarge: xLarge,
    ).value(this);
  }

  bool get isMobile => MediaQuery.of(this).size.width < AppBreakpoints.mobile;
  bool get isTablet =>
      MediaQuery.of(this).size.width >= AppBreakpoints.mobile &&
      MediaQuery.of(this).size.width < AppBreakpoints.tablet;
  bool get isDesktop =>
      MediaQuery.of(this).size.width >= AppBreakpoints.tablet &&
      MediaQuery.of(this).size.width < AppBreakpoints.desktop;
  bool get isLargeDesktop =>
      MediaQuery.of(this).size.width >= AppBreakpoints.desktop &&
      MediaQuery.of(this).size.width < AppBreakpoints.largeDesktop;
  bool get isXLarge => MediaQuery.of(this).size.width >= AppBreakpoints.largeDesktop;
}

/// Responsive grid delegate that adapts to screen size
class ResponsiveGridDelegate extends SliverGridDelegateWithFixedCrossAxisCount {
  const ResponsiveGridDelegate({
    required this.mobileCrossAxisCount,
    required this.tabletCrossAxisCount,
    required this.desktopCrossAxisCount,
    this.largeDesktopCrossAxisCount,
    this.mobileAspectRatio = 0.75,
    this.tabletAspectRatio = 0.75,
    this.desktopAspectRatio = 0.75,
    super.crossAxisSpacing = 12,
    super.mainAxisSpacing = 12,
  }) : super(
          crossAxisCount: 0, // Will be set dynamically
          childAspectRatio: 1.0, // Will be set dynamically
        );

  final int mobileCrossAxisCount;
  final int tabletCrossAxisCount;
  final int desktopCrossAxisCount;
  final int? largeDesktopCrossAxisCount;
  final double mobileAspectRatio;
  final double tabletAspectRatio;
  final double desktopAspectRatio;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    final width = constraints.crossAxisExtent;
    final breakpoint = AppBreakpoints.getBreakpoint(width);

    int crossAxisCount;
    double aspectRatio;

    switch (breakpoint) {
      case AppBreakpointType.mobile:
        crossAxisCount = mobileCrossAxisCount;
        aspectRatio = mobileAspectRatio;
        break;
      case AppBreakpointType.tablet:
        crossAxisCount = tabletCrossAxisCount;
        aspectRatio = tabletAspectRatio;
        break;
      case AppBreakpointType.desktop:
        crossAxisCount = desktopCrossAxisCount;
        aspectRatio = desktopAspectRatio;
        break;
      case AppBreakpointType.largeDesktop:
      case AppBreakpointType.xLarge:
        crossAxisCount = largeDesktopCrossAxisCount ?? desktopCrossAxisCount;
        aspectRatio = desktopAspectRatio;
        break;
    }

    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: crossAxisCount,
      childAspectRatio: aspectRatio,
      crossAxisSpacing: crossAxisSpacing,
      mainAxisSpacing: mainAxisSpacing,
    ).getLayout(constraints);
  }

  @override
  bool shouldRelayout(covariant SliverGridDelegate oldDelegate) {
    return true; // Always relayout on constraint changes
  }
}

/// Responsive container that constrains max width on large screens
class ResponsiveContainer extends StatelessWidget {
  final Widget child;
  final double? mobilePadding;
  final double? tabletPadding;
  final double? desktopPadding;
  final double maxWidth;

  const ResponsiveContainer({
    super.key,
    required this.child,
    this.mobilePadding = 16,
    this.tabletPadding = 24,
    this.desktopPadding = 32,
    this.maxWidth = 1400,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final breakpoint = AppBreakpoints.getBreakpoint(width);

    double horizontalPadding;
    switch (breakpoint) {
      case AppBreakpointType.mobile:
        horizontalPadding = mobilePadding!;
        break;
      case AppBreakpointType.tablet:
        horizontalPadding = tabletPadding!;
        break;
      case AppBreakpointType.desktop:
        horizontalPadding = desktopPadding!;
        break;
      case AppBreakpointType.largeDesktop:
      case AppBreakpointType.xLarge:
        horizontalPadding = desktopPadding!;
        break;
    }

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: child,
        ),
      ),
    );
  }
}

/// Responsive column/row that switches direction based on breakpoint
class ResponsiveFlex extends StatelessWidget {
  final List<Widget> children;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;
  final double spacing;
  final double runSpacing;
  final bool mobileColumn;
  final bool tabletColumn;

  const ResponsiveFlex({
    super.key,
    required this.children,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.mainAxisSize = MainAxisSize.max,
    this.spacing = 12,
    this.runSpacing = 12,
    this.mobileColumn = true,
    this.tabletColumn = false,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final breakpoint = AppBreakpoints.getBreakpoint(width);

    final isColumn = switch (breakpoint) {
      AppBreakpointType.mobile => mobileColumn,
      AppBreakpointType.tablet => tabletColumn,
      AppBreakpointType.desktop => false,
      AppBreakpointType.largeDesktop => false,
      AppBreakpointType.xLarge => false,
    };

    if (isColumn) {
      return Column(
        mainAxisAlignment: mainAxisAlignment,
        crossAxisAlignment: crossAxisAlignment,
        mainAxisSize: mainAxisSize,
        children: children
            .expand((widget) => [widget, SizedBox(height: spacing)])
            .take(children.length * 2 - 1)
            .toList(),
      );
    } else {
      return Wrap(
        alignment: WrapAlignment.start,
        crossAxisAlignment: crossAxisAlignment == CrossAxisAlignment.start
            ? WrapCrossAlignment.start
            : crossAxisAlignment == CrossAxisAlignment.end
                ? WrapCrossAlignment.end
                : WrapCrossAlignment.center,
        spacing: spacing,
        runSpacing: runSpacing,
        children: children,
      );
    }
  }
}

/// Aspect ratio box that maintains ratio and prevents layout shift
class AspectRatioBox extends StatelessWidget {
  final Widget child;
  final double aspectRatio;
  final Color? backgroundColor;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  const AspectRatioBox({
    super.key,
    required this.child,
    required this.aspectRatio,
    this.backgroundColor,
    this.borderRadius,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: borderRadius ?? BorderRadius.zero,
        child: ColoredBox(
          color: backgroundColor ?? Colors.transparent,
          child: child,
        ),
      ),
    );
  }
}

/// Prevents layout shift by reserving space for async content
class LayoutShiftPreventer extends StatelessWidget {
  final Widget child;
  final Widget? placeholder;
  final double? minHeight;
  final double? minWidth;
  final double? aspectRatio;

  const LayoutShiftPreventer({
    super.key,
    required this.child,
    this.placeholder,
    this.minHeight,
    this.minWidth,
    this.aspectRatio,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final effectiveMinHeight = minHeight ?? constraints.maxHeight;
        final effectiveMinWidth = minWidth ?? constraints.maxWidth;

        return SizedBox(
          width: effectiveMinWidth,
          height: aspectRatio != null ? effectiveMinWidth / aspectRatio! : effectiveMinHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              placeholder ?? const SizedBox.shrink(),
              child,
            ],
          ),
        );
      },
    );
  }
}

/// Responsive text that scales with screen size
class ResponsiveText extends StatelessWidget {
  final String text;
  final TextStyle? baseStyle;
  final double mobileSize;
  final double? tabletSize;
  final double? desktopSize;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  const ResponsiveText(
    this.text, {
    super.key,
    this.baseStyle,
    required this.mobileSize,
    this.tabletSize,
    this.desktopSize,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    final breakpoint = AppBreakpoints.getBreakpoint(MediaQuery.of(context).size.width);

    double fontSize;
    switch (breakpoint) {
      case AppBreakpointType.mobile:
        fontSize = mobileSize;
        break;
      case AppBreakpointType.tablet:
        fontSize = tabletSize ?? mobileSize * 1.1;
        break;
      case AppBreakpointType.desktop:
        fontSize = desktopSize ?? mobileSize * 1.2;
        break;
      case AppBreakpointType.largeDesktop:
      case AppBreakpointType.xLarge:
        fontSize = desktopSize ?? mobileSize * 1.3;
        break;
    }

    return Text(
      text,
      style: baseStyle?.copyWith(fontSize: fontSize) ??
          TextStyle(fontSize: fontSize),
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
    );
  }
}
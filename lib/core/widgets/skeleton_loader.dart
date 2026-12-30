import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class SkeletonLoader extends StatefulWidget {
  final Widget child;
  final bool isLoading;
  final double borderRadius;
  final Color? baseColor;
  final Color? highlightColor;
  final Duration animationDuration;

  const SkeletonLoader({
    super.key,
    required this.child,
    required this.isLoading,
    this.borderRadius = 12,
    this.baseColor,
    this.highlightColor,
    this.animationDuration = const Duration(milliseconds: 1200),
  });

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _shimmerAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    )..repeat(reverse: false);
    _shimmerAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isLoading) {
      return widget.child;
    }

    final baseColor = widget.baseColor ?? AppColors.creamDark;
    final highlightColor = widget.highlightColor ?? AppColors.cream;

    return AnimatedBuilder(
      animation: _shimmerAnimation,
      builder: (context, child) {
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [baseColor, highlightColor, baseColor],
              stops: [
                (_shimmerAnimation.value - 0.3).clamp(0.0, 1.0),
                _shimmerAnimation.value.clamp(0.0, 1.0),
                (_shimmerAnimation.value + 0.3).clamp(0.0, 1.0),
              ],
              transform: GradientRotation(0.5),
            ).createShader(bounds);
          },
          blendMode: BlendMode.srcATop,
          child: widget.child,
        );
      },
    );
  }
}

class SkeletonShapes {
  static Widget card({
    double? width,
    double? height,
    double borderRadius = 16,
    double aspectRatio = 0.75,
  }) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.creamDark,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }

  static Widget avatar({double radius = 24}) {
    return CircleAvatar(radius: radius, backgroundColor: AppColors.creamDark);
  }

  static Widget textLine({
    double? width,
    double height = 16,
    double borderRadius = 4,
    double maxWidthFactor = 1.0,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = width ?? constraints.maxWidth * maxWidthFactor;
        return Container(
          width: w,
          height: height,
          decoration: BoxDecoration(
            color: AppColors.creamDark,
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        );
      },
    );
  }

  static Widget textBlock({
    double? width,
    double lineHeight = 16,
    double spacing = 8,
    int lines = 2,
    double lastLineWidthFactor = 0.6,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(lines, (index) {
        final isLast = index == lines - 1;
        return Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : spacing),
          child: textLine(
            width: isLast ? null : width,
            height: lineHeight,
            maxWidthFactor: isLast ? lastLineWidthFactor : 1.0,
          ),
        );
      }),
    );
  }

  static Widget button({
    double? width,
    double height = 48,
    double borderRadius = 12,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.creamDark,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }

  static Widget productCard({double aspectRatio = 0.75}) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.creamDark,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                textLine(width: double.infinity, height: 18),
                const SizedBox(height: 8),
                textLine(width: 100, height: 14),
                const SizedBox(height: 8),
                textLine(width: 80, height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget petCard({double aspectRatio = 0.85}) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.creamDark,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                textLine(width: 120, height: 20),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      width: 60,
                      height: 20,
                      decoration: BoxDecoration(
                        color: AppColors.creamDark,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 60,
                      height: 20,
                      decoration: BoxDecoration(
                        color: AppColors.creamDark,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget grid({
    required int crossAxisCount,
    required int itemCount,
    double aspectRatio = 0.75,
    double spacing = 12,
  }) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: aspectRatio,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
      ),
      itemCount: itemCount,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemBuilder: (context, index) => productCard(aspectRatio: aspectRatio),
    );
  }
}

class DiscoverySkeleton extends StatelessWidget {
  final int cardCount;

  const DiscoverySkeleton({super.key, this.cardCount = 3});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: List.generate(cardCount, (index) {
        final reverseIndex = cardCount - 1 - index;
        final scale = 1.0 - (reverseIndex * 0.04);
        final offsetY = reverseIndex * 8.0;

        return Transform.scale(
          scale: scale,
          child: Transform.translate(
            offset: Offset(0, offsetY),
            child: SkeletonShapes.petCard(),
          ),
        );
      }),
    );
  }
}
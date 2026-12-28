import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_radius.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';

/// US-060: a shimmer placeholder for first loads, so the screen shows its
/// shape at once instead of a spinner.
///
/// One AnimationController per skeleton moves a soft highlight across every
/// grey block inside it (a gradient drawn through a ShaderMask), so a
/// skeleton with many blocks still costs one animation. It sits in a
/// RepaintBoundary, so the shimmer repaints only itself, never the screen.
/// When the phone asks for fewer animations it stays still.
///
/// Screen readers hear "Loading" once, not every grey block.
class Skeleton extends StatefulWidget {
  final Widget child;

  const Skeleton({super.key, required this.child});

  /// A post in the feed: shop row, 4:5 photo, then two text lines.
  const Skeleton.feedCard({super.key}) : child = const _FeedCardShape();

  /// A row in a list: a circle and two lines.
  const Skeleton.listTile({super.key}) : child = const _ListTileShape();

  /// A square cell in a photo grid.
  const Skeleton.gridCell({super.key}) : child = const SkeletonBlock(radius: 0);

  /// One block of any size, like the old SkeletonBox.
  Skeleton.box({super.key, double? width, required double height, double radius = AppRadius.card})
      : child = SkeletonBlock(width: width, height: height, radius: radius);

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.stop();
    } else if (!controller.isAnimating) {
      controller.repeat();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final base = AppColors.border;
    final shine = AppColors.card;
    return Semantics(
      label: AppStrings.loading,
      excludeSemantics: true,
      child: RepaintBoundary(
        child: still
            ? widget.child
            : AnimatedBuilder(
                animation: controller,
                child: widget.child,
                builder: (context, child) => ShaderMask(
                  blendMode: BlendMode.srcATop,
                  shaderCallback: (rect) => LinearGradient(
                    colors: [base, shine, base],
                    stops: const [0.35, 0.5, 0.65],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    // Slides from fully left of the box to fully right of it.
                    transform: _SlideX(controller.value * 2 - 1),
                  ).createShader(rect),
                  child: child,
                ),
              ),
      ),
    );
  }
}

/// Moves a gradient sideways by [fraction] of the box's width.
class _SlideX extends GradientTransform {
  final double fraction;

  const _SlideX(this.fraction);

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * fraction, 0, 0);
}

/// One grey block. Fills its space when no size is given.
class SkeletonBlock extends StatelessWidget {
  final double? width;
  final double? height;
  final double radius;
  final bool circle;

  const SkeletonBlock({super.key, this.width, this.height, this.radius = AppRadius.sm, this.circle = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.border,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
      ),
    );
  }
}

class _FeedCardShape extends StatelessWidget {
  const _FeedCardShape();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                SkeletonBlock(width: 40, height: 40, circle: true),
                AppSpacing.gapSm,
                SkeletonBlock(width: 120, height: 14),
              ],
            ),
          ),
          const AspectRatio(aspectRatio: 4 / 5, child: SkeletonBlock(radius: AppRadius.card)),
          AppSpacing.gapSm,
          const SkeletonBlock(width: 180, height: 16),
          AppSpacing.gapXs,
          const SkeletonBlock(width: 90, height: 14),
        ],
      ),
    );
  }
}

class _ListTileShape extends StatelessWidget {
  const _ListTileShape();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      child: Row(
        children: [
          SkeletonBlock(width: 40, height: 40, circle: true),
          AppSpacing.gapMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FractionallySizedBox(widthFactor: 0.6, child: SkeletonBlock(height: 14)),
                AppSpacing.gapXs,
                FractionallySizedBox(widthFactor: 0.9, child: SkeletonBlock(height: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

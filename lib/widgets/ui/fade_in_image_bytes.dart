import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_motion.dart';

/// US-060: a photo from memory (a post's cover, say) that fades in once it is
/// decoded, inside a box of fixed [aspectRatio], so the list around it never
/// jumps while it loads.
///
/// Pass the same Uint8List each time (Post.coverBytes is decoded once and
/// kept), and Flutter's image cache reuses the decoded picture: the second
/// time costs O(1). [cacheWidth] decodes it at the size it is drawn, not the
/// full photo, to keep memory low. A picture already in the cache shows at
/// once with no fade.
class FadeInImageBytes extends StatelessWidget {
  final Uint8List? bytes;
  final double aspectRatio;
  final int? cacheWidth;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  /// Shown when there are no bytes or the photo can't be read.
  final IconData fallbackIcon;
  final String? semanticLabel;

  const FadeInImageBytes({
    super.key,
    required this.bytes,
    this.aspectRatio = 4 / 5,
    this.cacheWidth,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.fallbackIcon = Icons.checkroom,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final data = bytes;
    final fallback = ColoredBox(
      color: AppColors.blueSoft,
      child: Center(child: Icon(fallbackIcon, color: AppColors.blue)),
    );
    final duration = AppMotion.of(context, AppMotion.normal);
    Widget content = data == null
        ? fallback
        : Image.memory(
            data,
            fit: fit,
            cacheWidth: cacheWidth,
            gaplessPlayback: true,
            semanticLabel: semanticLabel,
            errorBuilder: (_, __, ___) => fallback,
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
              if (wasSynchronouslyLoaded) return child;
              return AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: duration,
                curve: AppMotion.enter,
                child: child,
              );
            },
          );
    content = ColoredBox(color: AppColors.blueSoft, child: content);
    if (borderRadius != null) content = ClipRRect(borderRadius: borderRadius!, child: content);
    return AspectRatio(aspectRatio: aspectRatio, child: content);
  }
}

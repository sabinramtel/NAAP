import 'package:flutter/material.dart';

import 'ui/skeleton.dart';

/// Grey placeholder block shown while data loads (US-017, US-022).
///
/// US-060: now a thin wrapper around the shared shimmer [Skeleton], so older
/// callers get the same look. It stays still when the phone asks for less
/// motion.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const SkeletonBox({super.key, this.width, required this.height, this.radius = 14});

  @override
  Widget build(BuildContext context) => Skeleton.box(width: width, height: height, radius: radius);
}

import 'package:flutter/widgets.dart';

/// US-060: how long things move and how they ease. Short and calm, so the
/// app feels quick and nothing waits on an animation.
class AppMotion {
  AppMotion._();

  /// Presses, small state changes.
  static const Duration fast = Duration(milliseconds: 150);

  /// Fades, images appearing, tab changes.
  static const Duration normal = Duration(milliseconds: 250);

  /// Entrances on onboarding and the splash.
  static const Duration slow = Duration(milliseconds: 400);

  /// Things arriving or growing.
  static const Curve enter = Curves.easeOutCubic;

  /// Things moving from one place to another.
  static const Curve move = Curves.easeInOutCubic;

  /// True when the phone asks for fewer animations. Callers then show the
  /// final state at once.
  static bool reduced(BuildContext context) => MediaQuery.disableAnimationsOf(context);

  /// [d], or zero when the phone asks for fewer animations.
  static Duration of(BuildContext context, Duration d) => reduced(context) ? Duration.zero : d;
}

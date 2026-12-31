import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

extension AuthAnimations on Widget {
  // Smooth entrance from bottom
  Widget authFadeSlide({
    int delay = 0,
    double distance = 0.12,
  }) {
    return animate()
        .fadeIn(
          delay: Duration(milliseconds: delay),
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOut,
        )
        .slideY(
          begin: distance,
          end: 0,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
        );
  }

  // Logo entrance
  Widget authLogoEntrance({int delay = 0}) {
    return animate()
        .fadeIn(
          delay: Duration(milliseconds: delay),
          duration: const Duration(milliseconds: 650),
        )
        .scale(
          begin: const Offset(0.82, 0.82),
          end: const Offset(1, 1),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutBack,
        );
  }

  // Subtle button entrance
  Widget authButtonEntrance({int delay = 0}) {
    return animate()
        .fadeIn(
          delay: Duration(milliseconds: delay),
          duration: const Duration(milliseconds: 400),
        )
        .scale(
          begin: const Offset(0.96, 0.96),
          end: const Offset(1, 1),
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
        );
  }
}

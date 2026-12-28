import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_motion.dart';

/// US-060: makes a tappable card feel physical: it shrinks to 0.97 while a
/// finger is on it and gives a light tap feel when the finger lifts.
///
/// It only listens, so the card's own InkWell or onTap still gets the tap.
/// If the finger moves (the list is being scrolled) the card springs back
/// and there is no haptic. When the phone asks for fewer animations it never
/// shrinks. The scale is drawn in a RepaintBoundary, so only the card repaints.
class Pressable extends StatefulWidget {
  final Widget child;

  /// Optional: when given, Pressable handles the tap itself.
  final VoidCallback? onTap;

  const Pressable({super.key, required this.child, this.onTap});

  static const double pressedScale = 0.97;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool pressed = false;
  Offset? downAt;

  void _down(PointerDownEvent e) {
    downAt = e.position;
    setState(() => pressed = true);
  }

  void _move(PointerMoveEvent e) {
    final start = downAt;
    if (start != null && (e.position - start).distance > kTouchSlop) _release(lifted: false);
  }

  void _release({required bool lifted}) {
    if (lifted && downAt != null) HapticFeedback.selectionClick();
    downAt = null;
    if (pressed) setState(() => pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    Widget child = widget.child;
    if (widget.onTap != null) {
      child = GestureDetector(onTap: widget.onTap, behavior: HitTestBehavior.opaque, child: child);
    }
    return Listener(
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: (_) => _release(lifted: true),
      onPointerCancel: (_) => _release(lifted: false),
      child: RepaintBoundary(
        child: AnimatedScale(
          scale: pressed && !reduced ? Pressable.pressedScale : 1,
          duration: reduced ? Duration.zero : AppMotion.fast,
          curve: AppMotion.enter,
          child: child,
        ),
      ),
    );
  }
}

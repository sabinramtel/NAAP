import 'package:flutter/widgets.dart';

/// US-060: a sideways row of equal cards that stops with a card lined up at
/// the start, the way shopping apps' carousels do. It keeps the phone's own
/// feel (bounce on iOS, stretch on Android) and only picks where to stop.
class SnapScrollPhysics extends ScrollPhysics {
  /// One card plus the gap after it.
  final double itemExtent;

  const SnapScrollPhysics({required this.itemExtent, super.parent});

  @override
  SnapScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      SnapScrollPhysics(itemExtent: itemExtent, parent: buildParent(ancestor));

  /// Where a fling that ends at [offset] with [velocity] should stop: the
  /// nearest card edge, or the next one in the fling's direction when it is
  /// fast enough. Clamped to the row. Pure and O(1), so it is unit tested.
  static double snapTarget({
    required double offset,
    required double velocity,
    required double itemExtent,
    required double maxExtent,
    double minFlingVelocity = 50,
  }) {
    if (itemExtent <= 0) return offset.clamp(0, maxExtent);
    var index = offset / itemExtent;
    if (velocity > minFlingVelocity) {
      index = index.floorToDouble() + 1;
    } else if (velocity < -minFlingVelocity) {
      index = index.ceilToDouble() - 1;
    } else {
      index = index.roundToDouble();
    }
    return (index * itemExtent).clamp(0.0, maxExtent);
  }

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    // Past either end, let the parent bounce or stretch back as usual.
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final target = snapTarget(
      offset: position.pixels,
      velocity: velocity,
      itemExtent: itemExtent,
      maxExtent: position.maxScrollExtent,
      minFlingVelocity: toleranceFor(position).velocity,
    );
    if ((target - position.pixels).abs() < toleranceFor(position).distance) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity, tolerance: toleranceFor(position));
  }

  @override
  bool get allowImplicitScrolling => false;
}

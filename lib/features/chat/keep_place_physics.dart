import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Scroll physics for a chat that grows at the bottom.
///
/// The list is reversed, so offset 0 is the newest message. At the bottom the
/// view follows new messages. Further up it holds still: whatever is added
/// below is added to the offset as well, so the text being read does not move.
class KeepPlacePhysics extends ClampingScrollPhysics {
  /// Creates the physics.
  const KeepPlacePhysics({super.parent});

  /// Closer to the newest message than this counts as being at the bottom.
  static const double followWithin = 48;

  @override
  KeepPlacePhysics applyTo(ScrollPhysics? ancestor) =>
      KeepPlacePhysics(parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    final added = newPosition.maxScrollExtent - oldPosition.maxScrollExtent;
    if (added != 0 && oldPosition.pixels > followWithin) {
      return math.min(
        math.max(0, oldPosition.pixels + added),
        newPosition.maxScrollExtent,
      );
    }
    return super.adjustPositionForNewDimensions(
      oldPosition: oldPosition,
      newPosition: newPosition,
      isScrolling: isScrolling,
      velocity: velocity,
    );
  }
}

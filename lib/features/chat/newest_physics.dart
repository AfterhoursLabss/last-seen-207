import 'package:flutter/widgets.dart';

/// Scroll physics for a chat that grows at the bottom.
///
/// New messages lie below everything that was there when the chat was opened, so
/// whoever reads older ones is never moved. At the bottom the view follows what
/// arrives, in the same frame.
class NewestPhysics extends ClampingScrollPhysics {
  /// Creates the physics.
  const NewestPhysics({super.parent});

  /// Closer to the newest message than this counts as being at the bottom.
  static const double followWithin = 48;

  /// Whether the view shows the newest message.
  static bool isAtNewest(ScrollMetrics metrics) =>
      metrics.pixels <= metrics.minScrollExtent + followWithin;

  @override
  NewestPhysics applyTo(ScrollPhysics? ancestor) =>
      NewestPhysics(parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    if (!isScrolling && isAtNewest(oldPosition)) {
      return newPosition.minScrollExtent;
    }
    return super.adjustPositionForNewDimensions(
      oldPosition: oldPosition,
      newPosition: newPosition,
      isScrolling: isScrolling,
      velocity: velocity,
    );
  }
}

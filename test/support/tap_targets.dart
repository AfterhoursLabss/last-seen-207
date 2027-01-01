import 'dart:async';
import 'dart:ui' show FlutterView, Rect, Size;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

/// Everything that can be tapped is at least 48x48 dp.
///
/// Flutter's own [androidTapTargetGuideline] leaves out what is scrolled half
/// out of view, but only finds that edge when the list starts at the top left
/// of the screen. Below an app bar it reports half-visible rows as too small.
/// This one looks at the edge where it really is. The rule is the same.
class VisibleTapTargets extends MinimumTapTargetGuideline {
  /// Creates the guideline.
  const VisibleTapTargets()
    : super(
        size: const Size(48, 48),
        link: 'https://support.google.com/accessibility/android/answer/7101858',
      );

  @override
  FutureOr<Evaluation> evaluate(WidgetTester tester) {
    var result = const Evaluation.pass();
    for (final view in tester.binding.renderViews) {
      final root = view.owner!.semanticsOwner!.rootSemanticsNode!;
      result += _check(view.flutterView, root);
    }
    return result;
  }

  Evaluation _check(FlutterView view, SemanticsNode node) {
    var result = const Evaluation.pass();
    node.visitChildren((child) {
      result += _check(view, child);
      return true;
    });
    if (node.isMergedIntoParent || shouldSkipNode(node)) return result;
    var bounds = node.rect;
    for (
      SemanticsNode? current = node;
      current != null;
      current = current.parent
    ) {
      // Here both are in the coordinates of `current`.
      if (current != node &&
          current.flagsCollection.hasImplicitScrolling &&
          _isCut(bounds, current.rect)) {
        return result;
      }
      final transform = current.transform;
      if (transform != null) {
        bounds = MatrixUtils.transformRect(transform, bounds);
      }
    }
    if (_isCut(bounds, Offset.zero & view.physicalSize)) return result;
    final found = bounds.size / view.devicePixelRatio;
    if (found.width < size.width - precisionErrorTolerance ||
        found.height < size.height - precisionErrorTolerance) {
      result += Evaluation.fail(
        '$node: expected a tap target of at least $size, but found $found\n',
      );
    }
    return result;
  }

  static bool _isCut(Rect child, Rect frame) {
    const gap = 0.001;
    return child.top - frame.top <= gap || frame.bottom - child.bottom <= gap;
  }
}

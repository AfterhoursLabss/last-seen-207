import 'dart:async';
import 'dart:ui' show FlutterView, Rect, Size;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

// Flutter's own guidelines judge what is on the screen, but a list cuts its
// first and last row in half while it scrolls. Flutter looks for that edge in
// the wrong place as soon as there is an app bar above the list, and then
// reports half a button as too small, or the background as unreadable text.
// These two look at the edge where it is. The rules are the same.

/// Where [node] is on the screen, or null when something cuts part of it off.
Rect? _wholeRect(FlutterView view, SemanticsNode node) {
  bool isCut(Rect child, Rect frame) {
    const gap = 0.001;
    return child.top - frame.top <= gap || frame.bottom - child.bottom <= gap;
  }

  var bounds = node.rect;
  for (
    SemanticsNode? current = node;
    current != null;
    current = current.parent
  ) {
    // Here both are in the coordinates of `current`.
    if (current != node &&
        current.flagsCollection.hasImplicitScrolling &&
        isCut(bounds, current.rect)) {
      return null;
    }
    final transform = current.transform;
    if (transform != null) {
      bounds = MatrixUtils.transformRect(transform, bounds);
    }
  }
  return isCut(bounds, Offset.zero & view.physicalSize) ? null : bounds;
}

void _visit(
  WidgetTester tester,
  void Function(FlutterView view, SemanticsNode node) visitor,
) {
  for (final view in tester.binding.renderViews) {
    bool visit(SemanticsNode node) {
      visitor(view.flutterView, node);
      node.visitChildren(visit);
      return true;
    }

    visit(view.owner!.semanticsOwner!.rootSemanticsNode!);
  }
}

/// Everything that can be tapped is at least 48x48 dp.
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
    _visit(tester, (view, node) {
      if (node.isMergedIntoParent || shouldSkipNode(node)) return;
      final bounds = _wholeRect(view, node);
      if (bounds == null) return;
      final found = bounds.size / view.devicePixelRatio;
      if (found.width < size.width - precisionErrorTolerance ||
          found.height < size.height - precisionErrorTolerance) {
        result += Evaluation.fail(
          '$node: expected a tap target of at least $size, but found $found\n',
        );
      }
    });
    return result;
  }
}

/// All text has a contrast of at least 4.5:1, or 3:1 when it is large.
class VisibleTextContrast extends MinimumTextContrastGuideline {
  final Set<String> _cut = {};

  static String _key(SemanticsData data) =>
      '${data.label}|${data.rect}|${data.transform}';

  @override
  Future<Evaluation> evaluate(WidgetTester tester) {
    _cut.clear();
    _visit(tester, (view, node) {
      if (_wholeRect(view, node) == null) {
        _cut.add(_key(node.getSemanticsData()));
      }
    });
    return super.evaluate(tester);
  }

  @override
  bool shouldSkipNode(SemanticsData data) =>
      super.shouldSkipNode(data) || _cut.contains(_key(data));
}

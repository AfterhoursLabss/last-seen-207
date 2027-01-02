import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show FlutterView, Tristate;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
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
///
/// Flutter's own version takes its colours from a picture in which a thin letter
/// can be nothing but soft edges. How soft depends on the computer, so the same
/// text passed on a Mac and failed on Linux. This one looks at a picture that
/// is four times as sharp, where a letter has its real colour inside.
class VisibleTextContrast extends MinimumTextContrastGuideline {
  /// Creates the guideline.
  const VisibleTextContrast();

  static const double _sharpness = 4;

  @override
  Future<Evaluation> evaluate(WidgetTester tester) async {
    final pictures = <FlutterView, _Picture>{};
    for (final view in tester.binding.renderViews) {
      final layer = view.debugLayer! as OffsetLayer;
      final picture = await tester.binding.runAsync(() async {
        final image = await layer.toImage(
          view.paintBounds,
          pixelRatio: _sharpness / view.flutterView.devicePixelRatio,
        );
        final data = await image.toByteData();
        final picture = _Picture(
          data!.buffer.asUint32List(),
          image.width,
          image.height,
        );
        image.dispose();
        return picture;
      });
      pictures[view.flutterView] = picture!;
    }

    var result = const Evaluation.pass();
    _visit(tester, (view, node) {
      if (node.isInvisible ||
          node.isMergedIntoParent ||
          node.flagsCollection.isHidden ||
          node.flagsCollection.isEnabled == Tristate.isFalse) {
        return;
      }
      final data = node.getSemanticsData();
      final bounds = _wholeRect(view, node);
      if (bounds == null || shouldSkipNode(data)) return;
      final text = data.label.isEmpty ? data.value : data.label;
      for (final element in find.text(text).hitTestable().evaluate()) {
        final box = element.renderObject! as RenderBox;
        final rect = MatrixUtils.transformRect(
          box.getTransformTo(null),
          box.paintBounds,
        );
        final onScreen = Rect.fromPoints(
          rect.topLeft * view.devicePixelRatio,
          rect.bottomRight * view.devicePixelRatio,
        );
        // The same words can be somewhere else too.
        if (!onScreen.overlaps(bounds)) continue;
        final style = _styleOf(element);
        final wanted = targetContrastRatio(
          style.fontSize,
          bold: style.fontWeight == FontWeight.bold,
        );
        final found = pictures[view]!.contrastIn(
          Rect.fromPoints(
            rect.topLeft * _sharpness,
            rect.bottomRight * _sharpness,
          ),
        );
        if (found != null && found < wanted - 0.01) {
          result += Evaluation.fail(
            '"$text": expected a contrast of at least $wanted, but found '
            '${found.toStringAsFixed(2)}\n',
          );
        }
      }
    });
    return result;
  }

  static TextStyle _styleOf(Element element) {
    final widget = element.widget;
    if (widget is EditableText) return widget.style;
    final inherited = DefaultTextStyle.of(element).style;
    final own = (widget as Text).style;
    return own == null || own.inherit ? inherited.merge(own) : own;
  }
}

/// The pixels of a screen.
class _Picture {
  const _Picture(this._pixels, this._width, this._height);

  final Uint32List _pixels;
  final int _width;
  final int _height;

  /// The contrast between the most common light colour and the most common dark
  /// colour in [rect], or null when it is outside.
  double? contrastIn(Rect rect) {
    final area = rect.intersect(
      Rect.fromLTWH(0, 0, _width.toDouble(), _height.toDouble()),
    );
    if (area.width <= 0 || area.height <= 0) return null;
    final counts = <int, int>{};
    for (var y = area.top.floor(); y < area.bottom.ceil(); y++) {
      for (var x = area.left.floor(); x < area.right.ceil(); x++) {
        counts.update(
          _pixels[y * _width + x],
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
    }
    final colors = [
      for (final MapEntry(key: pixel, value: count) in counts.entries)
        (color: _colorOf(pixel), count: count),
    ];
    double lightness(Color color) => HSLColor.fromColor(color).lightness;
    final total = colors.fold(0, (sum, entry) => sum + entry.count);
    final average =
        colors.fold(0.0, (sum, e) => sum + lightness(e.color) * e.count) /
        total;
    Color? mostCommon({required bool isLight}) {
      var most = 0;
      Color? color;
      for (final entry in colors) {
        if (lightness(entry.color) > average != isLight) continue;
        if (entry.count > most) (color, most) = (entry.color, entry.count);
      }
      return color;
    }

    final light = mostCommon(isLight: true);
    final dark = mostCommon(isLight: false);
    // One flat colour: there is nothing to read.
    if (light == null || dark == null) return 1;
    return (light.computeLuminance() + 0.05) / (dark.computeLuminance() + 0.05);
  }

  /// The bytes are red, green, blue and alpha, and the first one is the lowest.
  static Color _colorOf(int pixel) => Color.fromARGB(
    pixel >> 24 & 0xFF,
    pixel & 0xFF,
    pixel >> 8 & 0xFF,
    pixel >> 16 & 0xFF,
  );
}

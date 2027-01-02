import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// Lets a new message push the older ones up, instead of making them jump.
///
/// It grows from the height [from], which is that of the bubble in which the
/// other person was typing.
class GrowIn extends StatefulWidget {
  /// Creates the movement.
  const GrowIn({
    super.key,
    required this.from,
    required this.onDone,
    required this.child,
  });

  /// The height at the start.
  final double from;

  /// Called at the end, or when it leaves the screen before that.
  final VoidCallback onDone;

  /// The message.
  final Widget child;

  @override
  State<GrowIn> createState() => _GrowInState();
}

class _GrowInState extends State<GrowIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.medium,
  );
  late final Animation<double> _curve = _controller.drive(
    CurveTween(curve: Motion.curve),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    _controller.duration = Motion.of(context, Motion.medium);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    widget.onDone();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _curve,
    builder: (context, child) =>
        _GrowingBox(from: widget.from, part: _curve.value, child: child),
    child: FadeTransition(opacity: _curve, child: widget.child),
  );
}

class _GrowingBox extends SingleChildRenderObjectWidget {
  const _GrowingBox({required this.from, required this.part, super.child});

  final double from;
  final double part;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGrowingBox(from, part);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderGrowingBox renderObject,
  ) => renderObject
    ..from = from
    ..part = part;
}

class _RenderGrowingBox extends RenderProxyBox {
  _RenderGrowingBox(this._from, this._part);

  double _from;
  set from(double value) {
    if (_from == value) return;
    _from = value;
    markNeedsLayout();
  }

  double _part;
  set part(double value) {
    if (_part == value) return;
    _part = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final child = this.child!
      ..layout(constraints.copyWith(minHeight: 0), parentUsesSize: true);
    final start = _from < child.size.height ? _from : child.size.height;
    size = constraints.constrain(
      Size(child.size.width, ui.lerpDouble(start, child.size.height, _part)!),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_part >= 1) {
      super.paint(context, offset);
      return;
    }
    context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      super.paint,
    );
  }
}

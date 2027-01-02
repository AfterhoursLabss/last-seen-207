import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// Three dots that wait for somebody.
class TypingDots extends StatefulWidget {
  /// Creates the dots.
  const TypingDots({super.key, required this.color, this.size = Sizes.dot});

  /// Their colour.
  final Color color;

  /// How big one of them is.
  final double size;

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.beat,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.isReduced(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(widget.size * 5, widget.size * 2),
      painter: _DotsPainter(_controller, widget.color, widget.size),
    ),
  );
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.time, this.color, this.diameter) : super(repaint: time);

  final Animation<double> time;
  final Color color;
  final double diameter;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 3; i++) {
      final phase = (time.value - i * 0.16) * 2 * math.pi;
      final lift = math.max(0, math.sin(phase));
      canvas.drawCircle(
        Offset(
          diameter / 2 + i * diameter * 2,
          size.height / 2 - lift * diameter * 0.45,
        ),
        diameter / 2,
        Paint()..color = color.withValues(alpha: 0.45 + 0.55 * lift),
      );
    }
  }

  @override
  bool shouldRepaint(_DotsPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.diameter != diameter;
}

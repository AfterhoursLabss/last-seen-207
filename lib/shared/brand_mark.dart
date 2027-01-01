import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// The app's mark: a speech bubble that is also the moon, and a clock that
/// shows 2:07. The launcher icon has the same shape.
class BrandMark extends StatelessWidget {
  /// Creates the mark.
  const BrandMark({super.key, required this.size});

  /// Width and height.
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: const _MarkPainter()),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  /// 2:07 as angles from twelve o'clock.
  static const double _minuteAngle = 42 * math.pi / 180;
  static const double _hourAngle = 63.5 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide * 0.48;
    final center = Offset(size.width * 0.51, size.height * 0.49);
    Offset onCircle(double degrees, double distance) {
      final angle = degrees * math.pi / 180;
      return center + Offset(math.cos(angle), math.sin(angle)) * distance;
    }

    // The bubble: a circle that runs out into a tail at the lower left.
    final start = onCircle(166, radius);
    final end = onCircle(104, radius);
    final tip = center + Offset(-1.02, 1) * radius;
    final intoTail =
        end +
        Offset(-math.sin(104 * math.pi / 180), math.cos(104 * math.pi / 180)) *
            radius *
            0.42;
    final outOfTail =
        start +
        Offset(math.sin(166 * math.pi / 180), -math.cos(166 * math.pi / 180)) *
            radius *
            0.5;
    final bubble = Path()
      ..moveTo(start.dx, start.dy)
      ..arcToPoint(end, radius: Radius.circular(radius), largeArc: true)
      ..quadraticBezierTo(intoTail.dx, intoTail.dy, tip.dx, tip.dy)
      ..quadraticBezierTo(outOfTail.dx, outOfTail.dy, start.dx, start.dy)
      ..close();
    canvas.drawPath(bubble, Paint()..color = AppColors.moon);

    final ink = Paint()
      ..color = AppColors.ink
      ..strokeCap = StrokeCap.round;
    Offset hand(double angle, double length) =>
        center + Offset(math.sin(angle), -math.cos(angle)) * radius * length;
    canvas
      ..drawLine(
        center,
        hand(_minuteAngle, 0.74),
        ink..strokeWidth = radius * 0.104,
      )
      ..drawLine(
        center,
        hand(_hourAngle, 0.54),
        ink..strokeWidth = radius * 0.136,
      )
      ..drawCircle(center, radius * 0.104, ink);
    for (final degrees in const [0.0, 90.0, 180.0, 270.0]) {
      canvas.drawCircle(onCircle(degrees, radius * 0.82), radius * 0.048, ink);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}

import 'package:flutter/widgets.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// A gem, cut from four triangles. It takes the colour of the icons around it.
class GemIcon extends StatelessWidget {
  /// Creates the icon.
  const GemIcon({super.key, this.size = Sizes.iconSmall, this.color});

  /// Width and height.
  final double size;

  /// Its colour. Without one it takes the colour of other icons here.
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _GemPainter(color ?? IconTheme.of(context).color!),
  );
}

class _GemPainter extends CustomPainter {
  const _GemPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    Offset at(double x, double y) => Offset(x * size.width, y * size.height);
    final top = [at(0.26, 0.14), at(0.74, 0.14)];
    final left = at(0.06, 0.4);
    final right = at(0.94, 0.4);
    final foot = at(0.5, 0.92);
    void fill(List<Offset> points, double strength) => canvas.drawPath(
      Path()..addPolygon(points, true),
      Paint()..color = color.withValues(alpha: color.a * strength),
    );
    fill([top[0], top[1], right, left], 0.95);
    fill([left, at(0.36, 0.4), foot], 0.6);
    fill([at(0.36, 0.4), at(0.64, 0.4), foot], 0.8);
    fill([at(0.64, 0.4), right, foot], 0.5);
  }

  @override
  bool shouldRepaint(_GemPainter oldDelegate) => oldDelegate.color != color;
}

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// A place that somebody shared: a small map with a pin, and where it is.
class PlaceMessage extends StatelessWidget {
  /// Creates the card.
  const PlaceMessage({super.key, required this.title, required this.text});

  /// The name of the place.
  final String title;

  /// How to find it.
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(Radii.picture),
          child: SizedBox(
            height: Space.x8 * 2,
            width: double.infinity,
            child: CustomPaint(
              painter: _MapPainter(
                ground: colors.sunken,
                street: colors.surface,
                water: colors.quiet,
                seed: title.hashCode,
              ),
              child: Center(
                child: Icon(
                  Icons.place_rounded,
                  size: Sizes.avatar,
                  color: colors.alert,
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.x1,
            Space.x1,
            Space.x1,
            Space.half,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.strong),
              if (text.isNotEmpty) Text(text, style: AppText.small),
            ],
          ),
        ),
      ],
    );
  }
}

/// Streets that could be anywhere.
class _MapPainter extends CustomPainter {
  const _MapPainter({
    required this.ground,
    required this.street,
    required this.water,
    required this.seed,
  });

  final Color ground;
  final Color street;
  final Color water;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = ground);
    final shift = (seed % 5) * Space.half;
    final river = Path()
      ..moveTo(-Space.x1, size.height * 0.9 - shift)
      ..cubicTo(
        size.width * 0.3,
        size.height * 0.55,
        size.width * 0.55,
        size.height * 1.15,
        size.width + Space.x1,
        size.height * 0.62 + shift,
      );
    canvas.drawPath(
      river,
      Paint()
        ..color = water
        ..style = PaintingStyle.stroke
        ..strokeWidth = Space.x3,
    );
    final wide = Paint()
      ..color = street
      ..strokeWidth = Space.x1;
    final narrow = Paint()
      ..color = street
      ..strokeWidth = Space.half;
    for (var x = shift; x < size.width; x += Space.x6) {
      canvas.drawLine(
        Offset(x, -Space.x1),
        Offset(x + Space.x3, size.height + Space.x1),
        narrow,
      );
    }
    for (var y = Space.x2 + shift; y < size.height; y += Space.x4) {
      canvas.drawLine(
        Offset(-Space.x1, y),
        Offset(size.width + Space.x1, y - Space.x2),
        narrow,
      );
    }
    canvas
      ..drawLine(
        Offset(size.width * 0.5 - Space.x2, -Space.x1),
        Offset(size.width * 0.5 + Space.x2, size.height + Space.x1),
        wide,
      )
      ..drawLine(
        Offset(-Space.x1, size.height * 0.58),
        Offset(size.width + Space.x1, size.height * 0.44),
        wide,
      );
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) =>
      oldDelegate.ground != ground ||
      oldDelegate.street != street ||
      oldDelegate.water != water ||
      oldDelegate.seed != seed;
}

import 'package:flutter/widgets.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/morse.dart';

/// The wall behind a chat. Its pattern is Morse code: whoever can read it finds
/// that somebody is listening.
class ChatWall extends StatelessWidget {
  /// Creates the wall.
  const ChatWall({super.key, required this.child});

  /// The chat.
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _WallPainter(context.colors.wall, context.colors.wallMark),
    child: child,
  );
}

class _WallPainter extends CustomPainter {
  const _WallPainter(this.wall, this.mark);

  static final List<String> _signs = morseOf('I HEAR YOU ');

  final Color wall;
  final Color mark;

  @override
  void paint(Canvas canvas, Size size) {
    const unit = Space.half;
    canvas.drawRect(Offset.zero & size, Paint()..color = wall);
    final paint = Paint()
      ..color = mark
      ..strokeWidth = unit
      ..strokeCap = StrokeCap.round;
    final text = _signs.join(' ');
    var place = 0;
    for (var y = Space.x3; y < size.height; y += Space.x4) {
      // Every line begins somewhere else, so that no columns appear.
      var x = -(place * 7 % 11) * unit;
      while (x < size.width) {
        final sign = text[place % text.length];
        place++;
        switch (sign) {
          case '.':
            canvas.drawLine(Offset(x, y), Offset(x, y), paint);
            x += unit * 3;
          case '-':
            canvas.drawLine(Offset(x, y), Offset(x + unit * 2, y), paint);
            x += unit * 5;
          default:
            x += unit * 4;
        }
      }
    }
  }

  @override
  bool shouldRepaint(_WallPainter oldDelegate) =>
      oldDelegate.wall != wall || oldDelegate.mark != mark;
}

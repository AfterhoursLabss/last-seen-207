import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/shared/story_picture.dart';

/// The picture of a video call. It moves a little, as if somebody was holding
/// the phone, and the face in it speaks with the voice.
class LivePicture extends StatefulWidget {
  /// Creates the picture.
  const LivePicture({super.key, required this.picture, this.loudness});

  /// Its id.
  final String picture;

  /// How loud the person in it is right now, from 0 to 1. Null when they are
  /// silent.
  final double Function()? loudness;

  @override
  State<LivePicture> createState() => _LivePictureState();
}

class _LivePictureState extends State<LivePicture>
    with SingleTickerProviderStateMixin {
  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: _round,
  );
  List<ImageProvider> _faces = const [];

  /// The face that shows: 0 is silent, higher ones are louder.
  int _face = 0;
  Duration _changed = Duration.zero;

  /// After this time the movement begins again.
  static const Duration _round = Duration(seconds: 24);

  /// A face stays at least this long. A phone with a bad network shows about
  /// eight pictures in a second.
  static const Duration _frame = Duration(milliseconds: 125);

  @override
  void initState() {
    super.initState();
    _time.addListener(_speak);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.isReduced(context)) {
      _time.stop();
    } else if (!_time.isAnimating) {
      unawaited(_time.repeat());
    }
    _load();
  }

  @override
  void didUpdateWidget(LivePicture oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.picture != widget.picture) _load();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  void _load() {
    final media = AppScope.read(context).media.picture(widget.picture);
    final bundle = DefaultAssetBundle.of(context);
    _face = 0;
    _faces = [
      if (media != null && media.talking.isNotEmpty)
        for (final asset in [media.asset, ...media.talking])
          AssetImage(asset, bundle: bundle),
    ];
    for (final face in _faces) {
      unawaited(precacheImage(face, context, onError: (_, _) {}));
    }
  }

  void _speak() {
    if (_faces.isEmpty) return;
    final now = _round * _time.value;
    if ((now - _changed).abs() < _frame) return;
    final loudness = widget.loudness?.call() ?? 0;
    final face = loudness < 0.2
        ? 0
        : math.min(_faces.length - 1, loudness < 0.55 ? 1 : 2);
    if (face == _face) return;
    _changed = now;
    setState(() => _face = face);
  }

  @override
  Widget build(BuildContext context) {
    final picture = _faces.isEmpty
        ? StoryPicture(picture: widget.picture)
        : Image(
            image: _faces[_face],
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => StoryPicture(picture: widget.picture),
          );
    if (Motion.isReduced(context)) return ClipRect(child: picture);
    return ClipRect(
      child: AnimatedBuilder(
        animation: _time,
        builder: (context, child) {
          final t = _time.value * 2 * math.pi;
          // Whole numbers of waves, so that the round has no seam.
          final x = math.sin(t * 3) * 0.6 + math.sin(t * 7) * 0.4;
          final y = math.sin(t * 2 + 1) * 0.6 + math.sin(t * 5) * 0.4;
          return Transform.translate(
            offset: Offset(x * Space.half, y * Space.half),
            child: Transform.scale(
              scale: 1.05 + 0.012 * math.sin(t),
              child: child,
            ),
          );
        },
        child: picture,
      ),
    );
  }
}

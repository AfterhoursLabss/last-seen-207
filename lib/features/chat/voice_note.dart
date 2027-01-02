import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/data/clip_player.dart';
import 'package:last_seen_207/engine/story_node.dart';
import 'package:last_seen_207/shared/durations.dart';

/// The inside of a voice note's bubble.
///
/// With a sound file it has a play button. The transcript is always there, and
/// it is all there is when the file is missing or broken.
class VoiceNote extends StatefulWidget {
  /// Creates the voice note.
  const VoiceNote({super.key, required this.node});

  /// The story node.
  final VoiceNode node;

  @override
  State<VoiceNote> createState() => _VoiceNoteState();
}

class _VoiceNoteState extends State<VoiceNote> {
  late final ClipDeck _deck = AppScope.read(context).clips;
  ClipPlayer? _player;

  @override
  void initState() {
    super.initState();
    final asset = AppScope.read(context).media.voice(widget.node);
    if (asset == null) return;
    final player = _deck.open(asset);
    _player = player;
    unawaited(player.load());
  }

  @override
  void dispose() {
    final player = _player;
    if (player != null) _deck.release(player);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    if (player == null) return _words(player: null);
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) => _words(player: player.hasFailed ? null : player),
    );
  }

  Widget _words({required ClipPlayer? player}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (player == null)
        _Label(duration: widget.node.duration)
      else
        _Controls(
          player: player,
          clip: widget.node.clip,
          duration: widget.node.duration,
          onPlay: () => unawaited(_deck.play(player)),
        ),
      const SizedBox(height: Space.half),
      Text(widget.node.transcript, style: AppText.body),
      if (player == null && kDebugMode)
        Text('Debug build: audio coming soon', style: AppText.small),
    ],
  );
}

class _Label extends StatelessWidget {
  const _Label({required this.duration});

  final Duration duration;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(
        Icons.mic_rounded,
        size: Sizes.iconSmall,
        color: AppColors.glowText,
      ),
      const SizedBox(width: Space.half),
      Flexible(
        child: Text(
          'Voice note, ${formatLength(duration)}',
          style: AppText.smallStrong,
        ),
      ),
    ],
  );
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.player,
    required this.clip,
    required this.duration,
    required this.onPlay,
  });

  final ClipPlayer player;
  final String clip;
  final Duration duration;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final length = player.isReady ? player.duration : duration;
    final hasStarted = player.position > Duration.zero && !player.isFinished;
    final shown = hasStarted ? player.position : length;
    final progress = !hasStarted || length == Duration.zero
        ? 0.0
        : player.position.inMilliseconds / length.inMilliseconds;
    return Row(
      children: [
        IconButton.filled(
          style: IconButton.styleFrom(
            backgroundColor: AppColors.liquid,
            foregroundColor: AppColors.paper,
            disabledBackgroundColor: AppColors.liquid,
            disabledForegroundColor: AppColors.mist,
          ),
          onPressed: !player.isReady
              ? null
              : player.isPlaying
              ? () => unawaited(player.pause())
              : onPlay,
          tooltip: player.isPlaying ? 'Pause voice note' : 'Play voice note',
          icon: Icon(
            player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          ),
        ),
        const SizedBox(width: Space.x1),
        Expanded(
          child: ExcludeSemantics(
            child: CustomPaint(
              size: const Size.fromHeight(Space.x3),
              painter: _WavePainter(seed: clip.hashCode, progress: progress),
            ),
          ),
        ),
        const SizedBox(width: Space.x1),
        Text(formatLength(shown), style: AppText.small),
      ],
    );
  }
}

/// Bars that look like speech. They are made up from the clip's id, and only
/// show how far the recording is.
class _WavePainter extends CustomPainter {
  const _WavePainter({required this.seed, required this.progress});

  final int seed;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const step = Space.x1;
    final count = size.width ~/ step;
    final random = math.Random(seed);
    final paint = Paint()
      ..strokeWidth = Space.half / 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < count; i++) {
      final swell = 0.5 + 0.5 * math.sin(i * 0.7);
      final share = 0.2 + 0.8 * swell * random.nextDouble();
      final height = (size.height - Space.half) * share;
      final x = step * (i + 0.5);
      paint.color = (i + 0.5) / count <= progress
          ? AppColors.paper
          : AppColors.glow;
      canvas.drawLine(
        Offset(x, (size.height - height) / 2),
        Offset(x, (size.height + height) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.seed != seed;
}

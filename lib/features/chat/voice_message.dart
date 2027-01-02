import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/data/clip_player.dart';
import 'package:last_seen_207/data/media_library.dart';
import 'package:last_seen_207/features/chat/bubble.dart';
import 'package:last_seen_207/shared/dates.dart';

/// A voice message: a button to play it, its waves, and its words.
class VoiceMessage extends StatefulWidget {
  /// Creates the message.
  const VoiceMessage({
    super.key,
    required this.recording,
    required this.words,
    required this.time,
    required this.isMine,
  });

  /// The recording, or null when the file is missing.
  final Recording? recording;

  /// What is said.
  final String words;

  /// The time in the corner.
  final MessageTime time;

  /// Whether the player sent it.
  final bool isMine;

  @override
  State<VoiceMessage> createState() => _VoiceMessageState();
}

class _VoiceMessageState extends State<VoiceMessage> {
  bool? _showsWords;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final colors = context.colors;
    final recording = widget.recording;
    final soft = widget.isMine ? colors.onMineSoft : colors.soft;
    final accent = widget.isMine ? colors.onMine : colors.accent;
    final showsWords =
        recording == null || (_showsWords ?? services.settings.value.showWords);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (recording != null)
          ListenableBuilder(
            listenable: services.clips,
            builder: (context, _) => _Player(
              recording: recording,
              clips: services.clips,
              soft: soft,
              accent: accent,
            ),
          ),
        if (showsWords)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.half),
            child: Text(widget.words, style: AppText.message),
          ),
        // The time keeps to the right, with the button for the words opposite.
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (recording == null)
              Icon(Icons.mic_off_rounded, size: Sizes.iconSmall, color: soft)
            else
              Flexible(
                child: _WordsButton(
                  isShowing: showsWords,
                  color: accent,
                  onPressed: () => setState(() => _showsWords = !showsWords),
                ),
              ),
            const SizedBox(width: Space.x1),
            widget.time,
          ],
        ),
      ],
    );
  }
}

class _WordsButton extends StatelessWidget {
  const _WordsButton({
    required this.isShowing,
    required this.color,
    required this.onPressed,
  });

  final bool isShowing;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(Radii.small),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            isShowing ? 'Hide the words' : 'Read the words',
            style: AppText.smallStrong.tint(color),
          ),
        ),
      ),
    ),
  );
}

class _Player extends StatelessWidget {
  const _Player({
    required this.recording,
    required this.clips,
    required this.soft,
    required this.accent,
  });

  final Recording recording;
  final ClipDeck clips;
  final Color soft;
  final Color accent;

  static const List<double> _speeds = [1, 1.5, 2];

  @override
  Widget build(BuildContext context) {
    final player = clips.asset == recording.asset ? clips.player : null;
    final hasFailed = player?.hasFailed ?? false;
    final isPlaying = player?.isPlaying ?? false;
    final position = player == null || player.isFinished
        ? Duration.zero
        : player.position;
    final length = recording.length;
    final part = length == Duration.zero
        ? 0.0
        : position.inMilliseconds / length.inMilliseconds;
    void toggle() {
      if (player == null || hasFailed) {
        unawaited(clips.open(recording.asset));
      } else if (isPlaying) {
        unawaited(player.pause());
      } else {
        unawaited(player.play());
      }
    }

    return Row(
      children: [
        Semantics(
          button: true,
          label: isPlaying
              ? 'Pause voice message'
              : 'Play voice message, ${formatLength(length)}',
          excludeSemantics: true,
          onTap: toggle,
          child: IconButton(
            onPressed: toggle,
            iconSize: Sizes.icon + Space.x1,
            color: accent,
            icon: Icon(
              hasFailed
                  ? Icons.refresh_rounded
                  : isPlaying
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded,
            ),
          ),
        ),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: player == null || !player.isReady
                ? null
                : (details) {
                    final box = context.findRenderObject()! as RenderBox;
                    final width = box.size.width - Sizes.tapTarget * 2;
                    final share = (details.localPosition.dx / width).clamp(
                      0.0,
                      1.0,
                    );
                    unawaited(player.seek(length * share));
                  },
            child: SizedBox(
              height: Space.x4,
              child: CustomPaint(
                painter: WavePainter(
                  wave: recording.wave,
                  part: part.clamp(0.0, 1.0),
                  played: accent,
                  ahead: soft.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: Sizes.tapTarget,
          child: player == null
              ? Text(
                  formatLength(length),
                  style: AppText.tiny.tint(soft),
                  textAlign: TextAlign.center,
                )
              : Semantics(
                  button: true,
                  label: 'Speed ${_nameOf(clips.speed)}',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => unawaited(
                      clips.setSpeed(
                        _speeds[(_speeds.indexOf(clips.speed) + 1) %
                            _speeds.length],
                      ),
                    ),
                    child: SizedBox(
                      height: Sizes.tapTarget,
                      child: Center(
                        child: Text(
                          _nameOf(clips.speed),
                          style: AppText.smallStrong.tint(accent),
                          textScaler: MediaQuery.textScalerOf(
                            context,
                          ).clamp(maxScaleFactor: 1.5),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  static String _nameOf(double speed) =>
      '${speed == speed.roundToDouble() ? speed.round() : speed}×';
}

/// Draws how loud a recording is, and how much of it was played.
class WavePainter extends CustomPainter {
  /// Creates the painter.
  const WavePainter({
    required this.wave,
    required this.part,
    required this.played,
    required this.ahead,
  });

  /// How loud it is from start to end, each from 0 to 1.
  final List<double> wave;

  /// The part that was played.
  final double part;

  /// The colour of that part.
  final Color played;

  /// The colour of the rest.
  final Color ahead;

  @override
  void paint(Canvas canvas, Size size) {
    if (wave.isEmpty) return;
    const width = 3.0;
    const gap = 2.0;
    final count = math.max(1, (size.width / (width + gap)).floor());
    for (var i = 0; i < count; i++) {
      // More bars than values, or the other way round: each bar takes the
      // loudest value in its share of the recording.
      final from = i * wave.length ~/ count;
      final to = math.max(from + 1, (i + 1) * wave.length ~/ count);
      var value = 0.0;
      for (var at = from; at < to && at < wave.length; at++) {
        value = math.max(value, wave[at]);
      }
      final height = math.max(width, value * size.height);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            i * (width + gap),
            (size.height - height) / 2,
            width,
            height,
          ),
          const Radius.circular(width),
        ),
        Paint()..color = (i + 0.5) / count <= part ? played : ahead,
      );
    }
  }

  @override
  bool shouldRepaint(WavePainter oldDelegate) =>
      oldDelegate.part != part ||
      oldDelegate.played != played ||
      oldDelegate.ahead != ahead ||
      oldDelegate.wave != wave;
}

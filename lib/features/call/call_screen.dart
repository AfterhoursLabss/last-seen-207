import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/data/clip_player.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_node.dart';
import 'package:last_seen_207/features/call/captions.dart';
import 'package:last_seen_207/shared/avatar.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/durations.dart';
import 'package:last_seen_207/shared/text_growth.dart';

enum _Phase { ringing, talking, ended }

/// A call: it rings, it is answered, and what is said shows as captions.
///
/// With a media file the captions follow the recording. Without one they
/// appear on a timer, and the call works the same.
class CallScreen extends StatefulWidget {
  /// Creates the screen. A call the player returns is answered at once.
  const CallScreen({super.key, required this.node, required this.isReturned});

  /// The call.
  final CallNode node;

  /// Whether the player is calling back.
  final bool isReturned;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen>
    with SingleTickerProviderStateMixin {
  late final ClipDeck _deck = AppScope.read(context).clips;
  late final AnimationController _timer;
  late final AppLifecycleListener _lifecycle;
  late final List<Duration> _starts = captionStarts(
    widget.node.lines,
    widget.node.duration,
  );
  _Phase _phase = _Phase.ringing;
  ClipPlayer? _clip;
  bool _hasStartedClip = false;
  bool _isLeaving = false;

  @override
  void initState() {
    super.initState();
    _timer = AnimationController(
      vsync: this,
      duration: widget.node.duration,
      // This is a clock, not decoration. It keeps its speed when the phone
      // asks for reduced motion.
      animationBehavior: AnimationBehavior.preserve,
    )..addStatusListener(_onTimer);
    // video_player does the same for recordings.
    _lifecycle = AppLifecycleListener(onHide: _timer.stop, onShow: _runTimer);
    final asset = AppScope.read(context).media.call(widget.node);
    if (asset != null) {
      final clip = _deck.open(asset);
      _clip = clip..addListener(_onClip);
      unawaited(clip.load());
    }
    if (widget.isReturned) {
      _answer();
    } else {
      unawaited(HapticFeedback.heavyImpact());
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _timer.dispose();
    final clip = _clip;
    if (clip != null) _deck.release(clip..removeListener(_onClip));
    super.dispose();
  }

  void _answer() {
    setState(() => _phase = _Phase.talking);
    _runTimer();
    _playClip();
  }

  /// Whether the captions have to keep time by themselves.
  bool get _isSilent => _clip == null || _clip!.hasFailed;

  void _runTimer() {
    if (_phase == _Phase.talking && _isSilent) _timer.forward();
  }

  void _playClip() {
    final clip = _clip;
    if (_phase != _Phase.talking || _hasStartedClip) return;
    if (clip == null || !clip.isReady) return;
    _hasStartedClip = true;
    unawaited(_deck.play(clip));
  }

  void _onTimer(AnimationStatus status) {
    if (status == AnimationStatus.completed) _hangUp();
  }

  void _onClip() {
    final clip = _clip!;
    if (clip.hasFailed) {
      // Goes on with captions only.
      if (!_timer.isAnimating) _runTimer();
    } else if (clip.isFinished) {
      if (_phase == _Phase.talking) _hangUp();
    } else {
      _playClip();
    }
    setState(() {});
  }

  void _hangUp() {
    if (_phase == _Phase.ended) return;
    // First, because stopping the clip reports back here.
    setState(() => _phase = _Phase.ended);
    _timer.stop();
    unawaited(_clip?.pause());
  }

  /// Goes to the chat, where the call is written down.
  void _leave() {
    if (_isLeaving) return;
    _isLeaving = true;
    final scope = AppScope.read(context);
    final threadId = widget.node.threadId;
    if (scope.player.isOpen(threadId)) {
      scope.navigator.backToThread(threadId);
    } else {
      scope.navigator.openThread(threadId);
    }
    scope.player.finishCall();
  }

  void _postpone() {
    if (_isLeaving) return;
    _isLeaving = true;
    AppScope.read(context).player.postponeCall();
    Navigator.pop(context);
  }

  /// How far the call is.
  Duration get _elapsed {
    if (_isSilent) return widget.node.duration * _timer.value;
    final clip = _clip!;
    // A recording can be a little longer or shorter than the story says. The
    // captions stretch with it.
    final length = clip.duration.inMilliseconds;
    if (length == 0) return Duration.zero;
    return widget.node.duration * (clip.position.inMilliseconds / length);
  }

  @override
  Widget build(BuildContext context) {
    final caller = AppScope.read(
      context,
    ).player.story.characters[widget.node.from]!;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        switch (_phase) {
          case _Phase.ringing:
            _postpone();
          case _Phase.talking:
            _hangUp();
          case _Phase.ended:
            _leave();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: ContentWidth(
            child: AnimatedBuilder(
              animation: _timer,
              builder: (context, _) => Column(
                children: [
                  Expanded(
                    child: _phase == _Phase.ringing
                        ? _Ringing(node: widget.node, caller: caller)
                        : _Talking(
                            caller: caller,
                            picture: _clip?.picture,
                            status: _phase == _Phase.ended
                                ? 'Call ended'
                                : formatLength(_elapsed),
                            lines: _linesSoFar,
                            isLive: _phase == _Phase.talking,
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(Space.x2),
                    child: _buttons(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<String> get _linesSoFar {
    if (_phase == _Phase.ended) return widget.node.lines;
    final elapsed = _elapsed;
    return [
      for (final (index, line) in widget.node.lines.indexed)
        if (_starts[index] <= elapsed) line,
    ];
  }

  Widget _buttons() => switch (_phase) {
    _Phase.ringing => _RingingButtons(onPostpone: _postpone, onAnswer: _answer),
    _Phase.talking => SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        style: quietButtonStyle,
        onPressed: _hangUp,
        icon: const Icon(Icons.call_end_rounded),
        label: const Text('End call'),
      ),
    ),
    _Phase.ended => SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: _leave,
        child: const Text('Back to the chat'),
      ),
    ),
  };
}

class _Ringing extends StatelessWidget {
  const _Ringing({required this.node, required this.caller});

  final CallNode node;
  final Character caller;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(Space.x3),
      child: Semantics(
        liveRegion: true,
        child: Column(
          children: [
            _RingingAvatar(caller: caller),
            const SizedBox(height: Space.x3),
            _CallerName(
              caller: caller,
              status: node.isVideo
                  ? 'Incoming video call'
                  : 'Incoming voice call',
            ),
          ],
        ),
      ),
    ),
  );
}

/// The caller's name in large letters, with the state of the call below it.
class _CallerName extends StatelessWidget {
  const _CallerName({required this.caller, required this.status});

  final Character caller;
  final String status;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(caller.name, style: AppText.statement, textAlign: TextAlign.center),
      const SizedBox(height: Space.x1),
      Text(
        status,
        style: AppText.body.copyWith(color: AppColors.mist),
        textAlign: TextAlign.center,
      ),
    ],
  );
}

/// The caller's avatar, with a ring that grows and fades while it rings.
class _RingingAvatar extends StatefulWidget {
  const _RingingAvatar({required this.caller});

  final Character caller;

  @override
  State<_RingingAvatar> createState() => _RingingAvatarState();
}

class _RingingAvatarState extends State<_RingingAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ring;

  @override
  void initState() {
    super.initState();
    _ring = AnimationController(vsync: this, duration: Motion.ring);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.isReduced(context)) {
      _ring
        ..stop()
        ..value = 0;
    } else {
      _ring.repeat();
    }
  }

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _RingPainter(_ring),
    child: Padding(
      padding: const EdgeInsets.all(Space.x3),
      child: Avatar.character(widget.caller, size: Sizes.avatarLarge),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.ring) : super(repaint: ring);

  final Animation<double> ring;

  @override
  void paint(Canvas canvas, Size size) {
    // It fades out in the first half, and then there is a pause.
    final progress = (ring.value * 2).clamp(0.0, 1.0);
    final grown = Motion.curve.transform(progress);
    canvas.drawCircle(
      size.center(Offset.zero),
      Sizes.avatarLarge / 2 + Space.x3 * grown,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = Space.half / 2
        ..color = AppColors.glow.withValues(alpha: 1 - progress),
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => oldDelegate.ring != ring;
}

class _Talking extends StatelessWidget {
  const _Talking({
    required this.caller,
    required this.picture,
    required this.status,
    required this.lines,
    required this.isLive,
  });

  final Character caller;
  final Widget? picture;
  final String status;
  final List<String> lines;
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final picture = this.picture;
    // With sound only there is room for the caller. On a small phone with
    // large text, the captions need that room more.
    final isRoomy =
        picture == null &&
        MediaQuery.sizeOf(context).height >
            Sizes.roomyHeight * textGrowth(context);
    return Column(
      children: [
        if (isRoomy)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.x3,
              Space.x8,
              Space.x3,
              Space.x2,
            ),
            child: Column(
              children: [
                Avatar.character(caller, size: Sizes.avatarLarge),
                const SizedBox(height: Space.x3),
                _CallerName(caller: caller, status: status),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.all(Space.x2),
            child: Row(
              children: [
                Avatar.character(caller),
                const SizedBox(width: Space.x2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(caller.name, style: AppText.bodyStrong),
                      Text(status, style: AppText.small),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (picture != null)
          Flexible(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Radii.card),
              child: picture,
            ),
          ),
        Expanded(
          child: SingleChildScrollView(
            reverse: true,
            padding: const EdgeInsets.all(Space.x3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, line) in lines.indexed)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.x2),
                    child: Semantics(
                      // Reads out the line that is being said.
                      liveRegion: isLive && index == lines.length - 1,
                      child: Text(
                        line,
                        style: AppText.caption.copyWith(
                          color: !isLive || index == lines.length - 1
                              ? AppColors.paper
                              : AppColors.mist,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "Not now" and "Answer", below each other when large text needs the room.
class _RingingButtons extends StatelessWidget {
  const _RingingButtons({required this.onPostpone, required this.onAnswer});

  final VoidCallback onPostpone;
  final VoidCallback onAnswer;

  @override
  Widget build(BuildContext context) {
    final answer = FilledButton(
      onPressed: onAnswer,
      child: const Text('Answer', textAlign: TextAlign.center),
    );
    final postpone = OutlinedButton(
      style: const ButtonStyle(
        minimumSize: WidgetStatePropertyAll(
          Size(Sizes.tapTarget, Sizes.button),
        ),
      ),
      onPressed: onPostpone,
      child: const Text('Not now', textAlign: TextAlign.center),
    );
    final pairWidth = Sizes.buttonPair * textGrowth(context);
    return LayoutBuilder(
      builder: (context, space) => space.maxWidth < pairWidth
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                answer,
                const SizedBox(height: Space.x1),
                postpone,
              ],
            )
          : Row(
              children: [
                Expanded(child: postpone),
                const SizedBox(width: Space.x2),
                Expanded(child: answer),
              ],
            ),
    );
  }
}

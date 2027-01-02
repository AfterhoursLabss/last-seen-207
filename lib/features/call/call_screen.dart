import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/director.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/data/phone.dart';
import 'package:last_seen_207/data/sound_effects.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/transcript.dart';
import 'package:last_seen_207/features/call/call_conductor.dart';
import 'package:last_seen_207/features/call/call_stage.dart';
import 'package:last_seen_207/features/chat/reply_tray.dart';
import 'package:last_seen_207/shared/avatar.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/dates.dart';

/// A call: it rings or dials, then one listens and answers.
class CallScreen extends StatefulWidget {
  /// Creates the screen for [node].
  const CallScreen({super.key, required this.node});

  /// The call.
  final CallNode node;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

enum _Phase { ringing, dialing, live, over }

class _CallScreenState extends State<CallScreen> with WidgetsBindingObserver {
  late final AppServices _services = AppScope.read(context);
  late final CallConductor _conductor = CallConductor(_services);
  final Stopwatch _length = Stopwatch();
  late _Phase _phase;
  Timer? _timer;
  Timer? _buzz;

  Director get _director => _services.director;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _conductor.addListener(_onConductor);
    unawaited(Phone.keepAwake(isOn: true));
    if (_director.call != null) {
      _phase = _Phase.live;
      _goLive();
    } else if (_director.hasToCall) {
      _phase = _Phase.dialing;
      _services.sounds.start(Loop.dial);
      _timer = Timer(const Duration(milliseconds: 3200), _pickUp);
    } else {
      _phase = _Phase.ringing;
      _services.sounds
        ..start(Loop.ring)
        ..buzz();
      _buzz = Timer.periodic(Motion.ring, (_) => _services.sounds.buzz());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _quiet();
    _timer?.cancel();
    _conductor
      ..removeListener(_onConductor)
      ..dispose();
    unawaited(Phone.keepAwake(isOn: false));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_phase != _Phase.live) return;
    if (state == AppLifecycleState.resumed) {
      _conductor.start();
      _length.start();
    } else if (state == AppLifecycleState.paused) {
      _conductor.stop();
      _length.stop();
    }
  }

  void _quiet() {
    _buzz?.cancel();
    _services.sounds
      ..stop(Loop.ring)
      ..stop(Loop.dial);
  }

  void _pickUp() {
    _quiet();
    _services.sounds.bump();
    _director.pickUp();
    setState(() => _phase = _Phase.live);
    _goLive();
  }

  void _goLive() {
    _length.start();
    _conductor.start();
  }

  void _decline() {
    _quiet();
    _director.decline();
    Navigator.of(context).pop();
  }

  void _onConductor() {
    if (!mounted) return;
    if (_conductor.isOver && _phase == _Phase.live) {
      _phase = _Phase.over;
      _length.stop();
    }
    if (_director.call == null && _phase == _Phase.over) {
      // The phone is put down: the chat is under it, or opens now.
      _phase = _Phase.over;
      final chat = widget.node.chat!;
      if (_director.openChat == chat) {
        Navigator.of(context).pop();
      } else {
        _services.navigator.openChat(chat);
      }
      return;
    }
    setState(() {});
  }

  Future<void> _leave() async {
    final name = _director.titleOf(widget.node.chat!);
    final leaves = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hang up already?'),
        content: Text(
          '$name still has something to say. You can skip ahead, and read it '
          'in the chat afterwards.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Skip ahead'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Stay on the line'),
          ),
        ],
      ),
    );
    if ((leaves ?? false) && mounted && _phase == _Phase.live) {
      _conductor.skipAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    const colors = Palette.midnight;
    return PopScope(
      // Back cannot end a call by accident.
      canPop: _phase == _Phase.over,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_phase == _Phase.live) unawaited(_leave());
        if (_phase == _Phase.ringing) _decline();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: systemBars(colors),
        child: Theme(
          data: buildAppTheme(colors),
          child: Builder(
            builder: (context) => Scaffold(
              backgroundColor: colors.ground,
              body: switch (_phase) {
                _Phase.ringing || _Phase.dialing => _Waiting(
                  node: widget.node,
                  isRinging: _phase == _Phase.ringing,
                  onPickUp: _pickUp,
                  onDecline: _decline,
                ),
                _Phase.live || _Phase.over => _Live(
                  node: widget.node,
                  conductor: _conductor,
                  length: _length,
                  isOver: _phase == _Phase.over,
                  onLeave: () => unawaited(_leave()),
                ),
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Before somebody picks up.
class _Waiting extends StatelessWidget {
  const _Waiting({
    required this.node,
    required this.isRinging,
    required this.onPickUp,
    required this.onDecline,
  });

  final CallNode node;
  final bool isRinging;
  final VoidCallback onPickUp;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final director = AppScope.read(context).director;
    final colors = context.colors;
    final chat = node.chat!;
    final kind = node.isVideo ? 'video call' : 'voice call';
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(Space.x3),
              child: Column(
                children: [
                  const SizedBox(height: Space.x3),
                  Text(
                    isRinging ? 'Incoming $kind' : 'Calling…',
                    style: AppText.body.tint(colors.soft),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Space.x1),
                  Text(
                    director.titleOf(chat),
                    style: AppText.statement,
                    textAlign: TextAlign.center,
                  ),
                  const Spacer(),
                  VoiceRings(child: CallFace(node: node)),
                  const Spacer(flex: 2),
                  const SizedBox(height: Space.x3),
                  if (isRinging)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        CallButton(
                          icon: Icons.call_end_rounded,
                          label: 'Decline',
                          color: Theme.of(context).colorScheme.error,
                          onColor: Theme.of(context).colorScheme.onError,
                          onPressed: onDecline,
                        ),
                        CallButton(
                          icon: node.isVideo
                              ? Icons.videocam_rounded
                              : Icons.call_rounded,
                          label: 'Accept',
                          color: Theme.of(context).colorScheme.primary,
                          onColor: Theme.of(context).colorScheme.onPrimary,
                          onPressed: onPickUp,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The face of the person or the group that is called.
class CallFace extends StatelessWidget {
  /// Creates the face for [node].
  const CallFace({super.key, required this.node});

  /// The call.
  final CallNode node;

  @override
  Widget build(BuildContext context) {
    final director = AppScope.read(context).director;
    final chat = node.chat!;
    final log =
        director.transcript.chats[chat] ??
        director.transcript.emptyChat(chat, director.state);
    return Avatar.chat(context, chat, log, size: Sizes.avatarLarge);
  }
}

/// A round button with its name under it.
class CallButton extends StatelessWidget {
  /// Creates the button.
  const CallButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
    this.onColor,
  });

  /// Its picture.
  final IconData icon;

  /// Its name.
  final String label;

  /// What it does.
  final VoidCallback? onPressed;

  /// Its colour.
  final Color? color;

  /// The colour of the picture on it.
  final Color? onColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: color ?? colors.surface,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: SizedBox.square(
                dimension: Sizes.callButton,
                child: Icon(icon, color: onColor ?? colors.text),
              ),
            ),
          ),
          const SizedBox(height: Space.half),
          Text(
            label,
            style: AppText.small.tint(colors.text),
            textScaler: MediaQuery.textScalerOf(
              context,
            ).clamp(maxScaleFactor: 1.3),
          ),
        ],
      ),
    );
  }
}

/// While one talks.
class _Live extends StatelessWidget {
  const _Live({
    required this.node,
    required this.conductor,
    required this.length,
    required this.isOver,
    required this.onLeave,
  });

  final CallNode node;
  final CallConductor conductor;
  final Stopwatch length;
  final bool isOver;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final director = AppScope.of(context).director;
    final colors = context.colors;
    final now = conductor.node;
    final entry = director.transcript.chats[node.chat]?.entries
        .whereType<CallEntry>()
        .lastOrNull;
    final isGroup = director.story.chats[node.chat]!.isGroup;
    final reply =
        !isOver &&
            now is ChoiceNode &&
            director.waiting == Waiting.reply &&
            director.call != null
        ? now
        : null;
    final sheet = now is SheetNode ? director.fill(now.text) : null;
    final caption = conductor.caption;
    final header = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.x2,
        vertical: Space.x1,
      ),
      child: Column(
        children: [
          Text(
            director.titleOf(node.chat!),
            style: AppText.heading.tint(colors.text),
            textAlign: TextAlign.center,
          ),
          _Clock(length: length, isOver: isOver),
        ],
      ),
    );
    final bottom = reply != null
        ? ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * Sizes.replyShare,
            ),
            child: ReplyTray(
              key: ValueKey(reply.id),
              node: reply,
              isInCall: true,
            ),
          )
        : SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.x2,
                Space.x1,
                Space.x2,
                Space.x2,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  CallButton(
                    icon: conductor.isSilent
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    label: conductor.isSilent ? 'Sound off' : 'Sound on',
                    onPressed: isOver
                        ? null
                        : () => conductor.setSilent(
                            isSilent: !conductor.isSilent,
                          ),
                  ),
                  CallButton(
                    icon: Icons.call_end_rounded,
                    label: 'Hang up',
                    color: Theme.of(context).colorScheme.error,
                    onColor: Theme.of(context).colorScheme.onError,
                    onPressed: isOver ? null : onLeave,
                  ),
                  CallButton(
                    icon: Icons.skip_next_rounded,
                    label: 'Next line',
                    onPressed: isOver ? null : conductor.skip,
                  ),
                ],
              ),
            ),
          );
    final words = _CaptionBox(
      caption: caption,
      showsName: isGroup || (caption?.isMine ?? false),
    );
    if (!node.isVideo) {
      return SafeArea(
        bottom: false,
        child: Column(
          children: [
            header,
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: VoiceRings(
                    loudness: () => conductor.loudness,
                    child: CallFace(node: node),
                  ),
                ),
              ),
            ),
            Expanded(flex: reply == null ? 1 : 2, child: words),
            bottom,
          ],
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  top: isGroup
                      ? MediaQuery.paddingOf(context).top + Space.x8
                      : 0,
                ),
                child: VideoStage(
                  call: node,
                  entry: entry,
                  conductor: conductor,
                ),
              ),
              if (!isGroup) _Shade(color: colors.ground),
              if (!isGroup)
                Positioned(
                  top: MediaQuery.paddingOf(context).top + Space.x8 + Space.x2,
                  right: Space.x2,
                  child: OwnTile(sheet: conductor.ownSheet),
                ),
              SafeArea(
                bottom: false,
                child: Align(alignment: Alignment.topCenter, child: header),
              ),
              if (sheet != null)
                Align(
                  alignment: const Alignment(0, 0.75),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Space.x3),
                    child: PaperSheet(key: ValueKey(now!.id), text: sheet),
                  ),
                )
              else if (!isGroup)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: Space.x8 * 3),
                    child: words,
                  ),
                ),
            ],
          ),
        ),
        if (isGroup)
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: Space.x8 * 2,
              maxHeight: MediaQuery.sizeOf(context).height * 0.3,
            ),
            child: words,
          ),
        bottom,
      ],
    );
  }
}

/// Makes the words on a picture readable.
class _Shade extends StatelessWidget {
  const _Shade({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.75),
            color.withValues(alpha: 0),
            color.withValues(alpha: 0),
            color.withValues(alpha: 0.95),
          ],
          stops: const [0, 0.22, 0.5, 1],
        ),
      ),
    ),
  );
}

/// The words of the line that is spoken.
class _CaptionBox extends StatelessWidget {
  const _CaptionBox({required this.caption, required this.showsName});

  final Caption? caption;
  final bool showsName;

  @override
  Widget build(BuildContext context) {
    final director = AppScope.read(context).director;
    final colors = context.colors;
    final caption = this.caption;
    if (caption == null) return const SizedBox.expand();
    final person = caption.person;
    final isSpoken = person != null || caption.isMine;
    return Semantics(
      liveRegion: true,
      child: AnimatedSwitcher(
        duration: Motion.of(context, Motion.short),
        child: Align(
          key: ValueKey(caption),
          alignment: Alignment.bottomCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.x3,
              vertical: Space.x1,
            ),
            child: ContentWidth(
              child: Column(
                children: [
                  if (showsName && isSpoken)
                    Text(
                      person == null ? 'You' : director.nameOf(person),
                      style: AppText.smallStrong.tint(
                        person == null
                            ? colors.accent
                            : colors.person(
                                director.story.people[person]!.tone,
                              ),
                      ),
                    ),
                  Text(
                    caption.text,
                    style: isSpoken
                        ? AppText.caption.tint(colors.text)
                        : AppText.body.tint(colors.soft),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How long the call has been going on.
class _Clock extends StatefulWidget {
  const _Clock({required this.length, required this.isOver});

  final Stopwatch length;
  final bool isOver;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  late final Timer _timer = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(
    widget.isOver
        ? 'Call ended  ·  ${formatLength(widget.length.elapsed)}'
        : formatLength(widget.length.elapsed),
    style: AppText.small
        .tint(context.colors.soft)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
  );
}

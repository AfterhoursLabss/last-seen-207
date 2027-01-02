import 'dart:async';

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/transcript.dart';
import 'package:last_seen_207/features/call/call_conductor.dart';
import 'package:last_seen_207/features/call/live_picture.dart';
import 'package:last_seen_207/shared/avatar.dart';

/// Somebody's face with rings around it. They grow with the voice, or go out by
/// themselves while the phone rings.
class VoiceRings extends StatefulWidget {
  /// Creates the rings.
  const VoiceRings({super.key, required this.child, this.loudness});

  /// How loud the voice is right now. Null while the phone rings.
  final double Function()? loudness;

  /// The face.
  final Widget child;

  @override
  State<VoiceRings> createState() => _VoiceRingsState();
}

class _VoiceRingsState extends State<VoiceRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: Motion.ring,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.isReduced(context)) {
      _time.stop();
    } else if (!_time.isAnimating) {
      unawaited(_time.repeat());
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _RingPainter(_time, widget.loudness, context.colors.accent),
    child: Padding(
      padding: const EdgeInsets.all(Space.x4),
      child: widget.child,
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.time, this.loudness, this.color) : super(repaint: time);

  final AnimationController time;
  final double Function()? loudness;
  final Color color;
  double _level = 0;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final inner = size.shortestSide / 2 - Space.x4;
    final loudness = this.loudness;
    if (loudness == null) {
      for (var i = 0; i < 2; i++) {
        final part = (time.value + i / 2) % 1;
        canvas.drawCircle(
          center,
          inner + Space.x4 * part,
          Paint()
            ..color = color.withValues(alpha: 0.35 * (1 - part))
            ..style = PaintingStyle.stroke
            ..strokeWidth = Sizes.stroke,
        );
      }
      return;
    }
    // It follows the voice, but does not jump.
    _level += (loudness() - _level) * 0.25;
    for (final (share, strength) in [(1.0, 0.14), (0.55, 0.22)]) {
      canvas.drawCircle(
        center,
        inner + Space.half + Space.x3 * _level * share,
        Paint()..color = color.withValues(alpha: strength),
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.loudness != loudness;
}

/// What one sees in a video call: a person, or a window for everybody.
class VideoStage extends StatelessWidget {
  /// Creates the stage.
  const VideoStage({
    super.key,
    required this.call,
    required this.entry,
    required this.conductor,
  });

  /// The call.
  final CallNode call;

  /// What was said in it so far.
  final CallEntry? entry;

  /// Plays it.
  final CallConductor conductor;

  @override
  Widget build(BuildContext context) {
    final director = AppScope.read(context).director;
    final words = director.story.words;
    final state = director.state;

    // The pictures that were shown last, for everybody who has one.
    String? whole;
    final ofPerson = <String, String>{};
    void look(CallPicture? shown) {
      if (shown == null) return;
      final of = shown.of;
      if (of == null) {
        whole = shown.picture;
      } else {
        ofPerson[words.personOf(of, state)] = shown.picture;
      }
    }

    for (final line in entry?.lines ?? const <CallLine>[]) {
      look(line.node?.shown);
    }
    final now = conductor.node;
    if (now is CallPartNode) look(now.shown);

    final people = _people(call, director.day!.nodes, (person) {
      return words.personOf(person, state);
    });
    final Widget picture;
    if (call.chat != null &&
        director.story.chats[call.chat]!.isGroup &&
        whole == null) {
      picture = _Windows(
        people: people,
        pictures: ofPerson,
        conductor: conductor,
      );
    } else {
      final id = whole ?? call.picture ?? '';
      picture = AnimatedSwitcher(
        duration: Motion.of(context, Motion.medium),
        child: LivePicture(
          key: ValueKey(id),
          picture: director.fill(id).toLowerCase(),
          loudness: () => conductor.loudness,
        ),
      );
    }
    return picture;
  }

  /// Everybody who says something in [call].
  static List<String> _people(
    CallNode call,
    List<Node> nodes,
    String Function(String) personOf,
  ) {
    final people = <String>{};
    final from = nodes.indexWhere((node) => node.id == call.id);
    for (final node in nodes.skip(from + 1)) {
      if (node is HangupNode) break;
      if (node is LineNode && node.from != 'me') {
        people.add(personOf(node.from));
      }
    }
    return people.toList();
  }
}

/// A window for each person, as in a group call.
class _Windows extends StatelessWidget {
  const _Windows({
    required this.people,
    required this.pictures,
    required this.conductor,
  });

  final List<String> people;
  final Map<String, String> pictures;
  final CallConductor conductor;

  @override
  Widget build(BuildContext context) {
    final count = people.length + 1;
    final columns = count <= 4 ? 2 : 3;
    final rows = (count / columns).ceil();
    return Padding(
      padding: const EdgeInsets.all(Space.half),
      child: Column(
        children: [
          for (var row = 0; row < rows; row++)
            Expanded(
              child: Row(
                children: [
                  for (
                    var i = row * columns;
                    i < (row + 1) * columns && i < count;
                    i++
                  )
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(Space.half / 2),
                        child: i < people.length
                            ? _Window(
                                person: people[i],
                                picture:
                                    pictures[people[i]] ?? 'cam_${people[i]}',
                                conductor: conductor,
                              )
                            : const _OwnWindow(),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Window extends StatelessWidget {
  const _Window({
    required this.person,
    required this.picture,
    required this.conductor,
  });

  final String person;
  final String picture;
  final CallConductor conductor;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.read(context);
    final colors = context.colors;
    final speaks = conductor.caption?.person == person;
    return AnimatedContainer(
      duration: Motion.of(context, Motion.short),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(Radii.picture),
        border: Border.all(
          color: speaks ? colors.accent : colors.surface,
          width: Sizes.stroke,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (services.media.picture(picture) == null)
            Center(
              child: LayoutBuilder(
                builder: (context, constraints) => Avatar.person(
                  context,
                  person,
                  size: (constraints.biggest.shortestSide * 0.6).clamp(
                    Space.x3,
                    Sizes.avatarLarge,
                  ),
                ),
              ),
            )
          else
            LivePicture(
              key: ValueKey(picture),
              picture: picture,
              loudness: speaks ? () => conductor.loudness : null,
            ),
          _WindowName(services.director.nameOf(person)),
        ],
      ),
    );
  }
}

class _OwnWindow extends StatelessWidget {
  const _OwnWindow();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.quiet,
        borderRadius: BorderRadius.circular(Radii.picture),
      ),
      clipBehavior: Clip.antiAlias,
      child: const Stack(
        fit: StackFit.expand,
        children: [
          Center(child: _OwnLetter()),
          _WindowName('You'),
        ],
      ),
    );
  }
}

class _OwnLetter extends StatelessWidget {
  const _OwnLetter();

  @override
  Widget build(BuildContext context) {
    final name = AppScope.read(context).director.state.values['name'] ?? '';
    return ExcludeSemantics(
      child: Text(
        name.isEmpty ? 'You' : name.characters.first.toUpperCase(),
        style: AppText.title.tint(context.colors.onQuiet),
        textScaler: TextScaler.noScaling,
      ),
    );
  }
}

class _WindowName extends StatelessWidget {
  const _WindowName(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomLeft,
    child: Container(
      margin: const EdgeInsets.all(Space.half),
      padding: const EdgeInsets.symmetric(
        horizontal: Space.x1,
        vertical: Space.half / 2,
      ),
      decoration: BoxDecoration(
        color: context.colors.scrim,
        borderRadius: BorderRadius.circular(Radii.small),
      ),
      child: Text(
        name,
        style: AppText.tinyStrong.tint(context.colors.onMine),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
      ),
    ),
  );
}

/// What somebody writes on paper and holds into the camera.
class PaperSheet extends StatelessWidget {
  /// Creates the sheet.
  const PaperSheet({super.key, required this.text, this.isSmall = false});

  /// The words.
  final String text;

  /// Whether it is the small picture of the player.
  final bool isSmall;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Transform.rotate(
      angle: isSmall ? 0 : -0.025,
      child: Container(
        constraints: BoxConstraints(
          minHeight: isSmall ? 0 : Space.x8 * 2,
          minWidth: isSmall ? 0 : Space.x8 * 3,
        ),
        padding: EdgeInsets.all(isSmall ? Space.half : Space.x3),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(Radii.tail),
          boxShadow: [BoxShadow(color: colors.scrim, blurRadius: Space.x2)],
        ),
        alignment: Alignment.center,
        child: isSmall
            ? FittedBox(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: Space.x8 * 3),
                  child: Text(
                    text,
                    style: AppText.handLarge.tint(colors.onCard),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : Semantics(
                liveRegion: true,
                child: Text(
                  text,
                  style: AppText.handLarge.tint(colors.onCard),
                  textAlign: TextAlign.center,
                ),
              ),
      ),
    );
  }
}

/// The small picture of the player in a video call.
class OwnTile extends StatelessWidget {
  /// Creates the tile. [sheet] is what the player holds up.
  const OwnTile({super.key, this.sheet});

  /// What the player has written on paper.
  final String? sheet;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final sheet = this.sheet;
    return Semantics(
      label: sheet == null ? null : 'You hold up: $sheet',
      excludeSemantics: true,
      child: Container(
        width: Space.x8 + Space.x3,
        height: Space.x8 * 2,
        decoration: BoxDecoration(
          color: colors.quiet,
          borderRadius: BorderRadius.circular(Radii.picture),
          border: Border.all(color: colors.line),
        ),
        padding: const EdgeInsets.all(Space.x1),
        child: sheet == null
            ? const Center(child: _OwnLetter())
            : PaperSheet(text: sheet, isSmall: true),
      ),
    );
  }
}

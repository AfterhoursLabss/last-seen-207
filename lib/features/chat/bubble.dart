import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/shared/dates.dart';

/// The shape of a message, on the left or on the right.
class Bubble extends StatelessWidget {
  /// Creates a bubble.
  const Bubble({
    super.key,
    required this.isMine,
    required this.startsRun,
    required this.endsRun,
    required this.child,
    this.sender,
    this.senderColor,
    this.padding = textPadding,
    this.onLongPress,
    this.reactions = const [],
  });

  /// The space around text.
  static const EdgeInsets textPadding = EdgeInsets.fromLTRB(
    Space.x1 + Space.half,
    Space.x1,
    Space.x1 + Space.half,
    Space.x1,
  );

  /// The space around a picture.
  static const EdgeInsets picturePadding = EdgeInsets.all(Space.half);

  /// Whether the player wrote it.
  final bool isMine;

  /// Whether it is the first of several messages of one person.
  final bool startsRun;

  /// Whether it is the last of them.
  final bool endsRun;

  /// The name above the message, in a group.
  final String? sender;

  /// The colour of the name.
  final Color? senderColor;

  /// The space around [child].
  final EdgeInsets padding;

  /// What a long press does.
  final VoidCallback? onLongPress;

  /// Emojis on the message.
  final List<String> reactions;

  /// The message.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const round = Radius.circular(Radii.card);
    const tight = Radius.circular(Radii.tail);
    final shape = BorderRadius.only(
      topLeft: isMine || startsRun ? round : tight,
      bottomLeft: isMine || endsRun ? round : tight,
      topRight: !isMine || startsRun ? round : tight,
      bottomRight: !isMine || endsRun ? round : tight,
    );
    final name = sender;
    final bubble = Material(
      color: isMine ? colors.mine : colors.theirs,
      borderRadius: shape,
      clipBehavior: Clip.antiAlias,
      // The long press is offered to screen readers as an action of the whole
      // message.
      child: GestureDetector(
        onLongPress: onLongPress,
        excludeFromSemantics: true,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: isMine ? colors.onMine : colors.text),
          child: Padding(
            padding: padding,
            child: name == null
                ? child
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          padding == textPadding ? 0 : Space.x1,
                          padding == textPadding ? 0 : Space.half,
                          0,
                          Space.half / 2,
                        ),
                        child: Text(
                          name,
                          style: AppText.smallStrong.tint(
                            senderColor ?? colors.accent,
                          ),
                        ),
                      ),
                      child,
                    ],
                  ),
          ),
        ),
      ),
    );
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: LayoutBuilder(
        builder: (context, constraints) => ConstrainedBox(
          constraints: BoxConstraints(
            // Large letters need the whole width.
            maxWidth:
                constraints.maxWidth *
                math.min(
                  1,
                  Sizes.bubbleShare *
                      math.max(1, MediaQuery.textScalerOf(context).scale(1)),
                ),
          ),
          child: reactions.isEmpty
              ? bubble
              : Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.x2),
                      child: bubble,
                    ),
                    Positioned(
                      bottom: 0,
                      left: isMine ? null : Space.x1,
                      right: isMine ? Space.x1 : null,
                      child: _Reactions(reactions),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Reactions extends StatelessWidget {
  const _Reactions(this.emojis);

  final List<String> emojis;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Reactions: ${emojis.join(' ')}',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.x1,
        vertical: Space.half / 2,
      ),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(Radii.large),
        border: Border.all(color: context.colors.wall, width: Sizes.stroke),
      ),
      child: Text(
        emojis.toSet().join(),
        style: AppText.small,
        textScaler: TextScaler.noScaling,
      ),
    ),
  );
}

/// The time of a message, and how far it got.
class MessageTime extends StatelessWidget {
  /// Creates the label.
  const MessageTime({
    super.key,
    required this.time,
    this.ticks,
    this.isEdited = false,
    this.color,
  });

  /// When it was sent.
  final DateTime time;

  /// How far it got. Null for messages of other people.
  final Ticks? ticks;

  /// Whether it was changed.
  final bool isEdited;

  /// Another colour, for a time that lies on a picture.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ticks = this.ticks;
    final color =
        this.color ?? (ticks == null ? colors.soft : colors.onMineSoft);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          [if (isEdited) 'edited ', formatTime(context, time)].join(),
          style: AppText.tiny.tint(color),
        ),
        if (ticks != null) ...[
          const SizedBox(width: Space.half),
          Icon(
            ticks == Ticks.sent ? Icons.done_rounded : Icons.done_all_rounded,
            size: Sizes.iconSmall,
            color: ticks == Ticks.read ? colors.moon : color,
            semanticLabel: switch (ticks) {
              Ticks.sent => 'sent',
              Ticks.delivered => 'delivered',
              Ticks.read => 'read',
            },
          ),
        ],
      ],
    );
  }
}

/// Text with the time in its last line, when there is room for it.
class TextWithTime extends StatelessWidget {
  /// Creates the text.
  const TextWithTime({
    super.key,
    required this.text,
    required this.time,
    this.style,
  });

  /// The words.
  final String text;

  /// The time.
  final MessageTime time;

  /// How the words look.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Text.rich(
        TextSpan(
          text: text,
          style: style ?? AppText.message,
          children: [
            // Keeps a place free for the time. It breaks into a new line by
            // itself when the last one is full.
            WidgetSpan(
              child: ExcludeSemantics(
                child: Visibility(
                  visible: false,
                  maintainSize: true,
                  maintainState: true,
                  maintainAnimation: true,
                  child: Padding(
                    padding: const EdgeInsets.only(left: Space.x1),
                    child: time,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      Positioned(right: 0, bottom: 0, child: time),
    ],
  );
}

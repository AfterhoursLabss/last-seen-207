import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/transcript.dart';
import 'package:last_seen_207/features/chat/bubble.dart';
import 'package:last_seen_207/features/chat/doc_message.dart';
import 'package:last_seen_207/features/chat/message_menu.dart';
import 'package:last_seen_207/features/chat/photo_message.dart';
import 'package:last_seen_207/features/chat/place_message.dart';
import 'package:last_seen_207/features/chat/voice_message.dart';
import 'package:last_seen_207/features/chats/preview.dart';
import 'package:last_seen_207/shared/avatar.dart';

/// One message in a chat, whatever it is.
class MessageBubble extends StatelessWidget {
  /// Creates the message.
  const MessageBubble({
    super.key,
    required this.entry,
    required this.isGroup,
    required this.startsRun,
    required this.endsRun,
    required this.ticks,
  });

  /// The message.
  final MessageEntry entry;

  /// Whether several people write in this chat.
  final bool isGroup;

  /// Whether it is the first of several messages of one person.
  final bool startsRun;

  /// Whether it is the last of them.
  final bool endsRun;

  /// How far it got, for messages of the player.
  final Ticks? ticks;

  /// Up to three emojis and nothing else.
  static final RegExp _onlyEmojis = RegExp(
    r'^(?:\s*(?:\p{Regional_Indicator}{2}|\p{Extended_Pictographic}'
    r'(?:\p{Emoji_Modifier}|\uFE0F|\u200D\p{Extended_Pictographic})*)\s*){1,3}$',
    unicode: true,
  );

  @override
  Widget build(BuildContext context) {
    final services = AppScope.read(context);
    final director = services.director;
    final colors = context.colors;
    final person = entry.person;
    final name = person == null ? null : director.nameOf(person);
    final tone = person == null
        ? colors.accent
        : colors.person(director.story.people[person]!.tone);
    final node = entry.node;
    final time = MessageTime(
      time: entry.time,
      ticks: ticks,
      isEdited: entry.isEdited,
    );
    final mine = director.state.reactions[entry.id];
    final isBare =
        !entry.isRetracted &&
        entry.quoted == null &&
        (node == null || node is SayNode) &&
        _onlyEmojis.hasMatch(entry.text);
    void openMenu() => showMessageMenu(context, entry);

    final content = _content(context, time);
    final showsName = isGroup && startsRun && name != null;
    final Widget message = isBare
        ? _BareEmojis(
            text: entry.text,
            time: time,
            isMine: entry.isMine,
            onLongPress: openMenu,
          )
        : Bubble(
            isMine: entry.isMine,
            startsRun: startsRun,
            endsRun: endsRun,
            sender: showsName ? name : null,
            senderColor: tone,
            padding: content is TextWithTime || content is _Deleted
                ? Bubble.textPadding
                : _paddingOf(node),
            onLongPress: entry.isRetracted ? null : openMenu,
            reactions: [...entry.reactions.values, ?mine],
            child: entry.quoted == null
                ? content
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Quote(entry.quoted!, isOnMine: entry.isMine),
                      const SizedBox(height: Space.half),
                      content,
                    ],
                  ),
          );

    final hasAvatar =
        isGroup &&
        !entry.isMine &&
        MediaQuery.textScalerOf(context).scale(1) < 1.5;
    final said = switch (node) {
      null || SayNode() => true,
      _ => entry.isRetracted,
    };
    final row = hasAvatar
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (endsRun)
                Avatar.person(context, person!, size: Sizes.avatarSmall)
              else
                const SizedBox(width: Sizes.avatarSmall),
              const SizedBox(width: Space.x1),
              Expanded(child: message),
            ],
          )
        : message;
    return Semantics(
      container: true,
      label: said ? '${name ?? 'You'}:' : null,
      customSemanticsActions: entry.isRetracted
          ? null
          : {const CustomSemanticsAction(label: 'React or copy'): openMenu},
      child: said ? MergeSemantics(child: row) : row,
    );
  }

  static EdgeInsets _paddingOf(MessageNode? node) => switch (node) {
    PhotoNode() || DocNode() || PlaceNode() => Bubble.picturePadding,
    VoiceNode() => const EdgeInsets.fromLTRB(
      Space.half,
      Space.half,
      Space.x1 + Space.half,
      Space.half,
    ),
    _ => Bubble.textPadding,
  };

  Widget _content(BuildContext context, MessageTime time) {
    if (entry.isRetracted) return _Deleted(time: time);
    final services = AppScope.read(context);
    final director = services.director;
    final node = entry.node;
    switch (node) {
      case null || SayNode():
        return TextWithTime(text: entry.text, time: time);
      case VoiceNode(:final audio, :final voice):
        final speaker = voice == null
            ? entry.person
            : director.story.words.personOf(voice, director.state);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (voice != null) const _Forwarded(),
            VoiceMessage(
              recording: services.media.recording(audio, speaker),
              words: entry.text,
              time: time,
              isMine: entry.isMine,
            ),
          ],
        );
      case PhotoNode(:final picture, :final isForPass):
        return PhotoMessage(
          id: entry.id,
          picture: director.fill(picture).toLowerCase(),
          caption: entry.text,
          time: time,
          isLocked: isForPass && !director.state.wallet.hasPass,
        );
      case DocNode(:final title, :final rows):
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            DocMessage(
              title: director.fill(title),
              rows: [
                for (final row in rows)
                  [for (final cell in row) director.fill(cell)],
              ],
            ),
            _Caption(text: entry.text, time: time),
          ],
        );
      case PlaceNode(:final title):
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            PlaceMessage(title: director.fill(title), text: entry.text),
            _Caption(text: '', time: time),
          ],
        );
    }
  }
}

/// The words and the time under a picture or a sheet of paper.
class _Caption extends StatelessWidget {
  const _Caption({required this.text, required this.time});

  final String text;
  final MessageTime time;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: Space.x1,
      vertical: Space.half,
    ),
    child: text.isEmpty
        ? Align(alignment: Alignment.centerRight, child: time)
        : TextWithTime(text: text, time: time),
  );
}

/// The message that is answered.
class _Quote extends StatelessWidget {
  const _Quote(this.entry, {required this.isOnMine});

  final MessageEntry entry;
  final bool isOnMine;

  @override
  Widget build(BuildContext context) {
    final director = AppScope.read(context).director;
    final colors = context.colors;
    final person = entry.person;
    final tone = isOnMine
        ? colors.onMine
        : person == null
        ? colors.accent
        : colors.person(director.story.people[person]!.tone);
    final ground = isOnMine ? colors.mine : colors.theirs;
    final ink = isOnMine ? colors.onMine : colors.text;
    final preview = Preview.ofEntry(entry)!;
    return Semantics(
      label: 'Answer to',
      child: Container(
        decoration: BoxDecoration(
          color: Color.alphaBlend(ink.withValues(alpha: 0.06), ground),
          borderRadius: BorderRadius.circular(Radii.small),
          border: Border(
            left: BorderSide(color: tone, width: Space.half),
          ),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.x1,
          vertical: Space.half,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              person == null ? 'You' : director.nameOf(person),
              style: AppText.tinyStrong.tint(tone),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (preview.icon != null) ...[
                  Icon(preview.icon, size: Sizes.iconSmall, color: ink),
                  const SizedBox(width: Space.half),
                ],
                Flexible(
                  child: Text(
                    preview.text,
                    style: AppText.small.tint(ink),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Forwarded extends StatelessWidget {
  const _Forwarded();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: Space.x1, top: Space.half),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.shortcut_rounded,
          size: Sizes.iconSmall,
          color: DefaultTextStyle.of(context).style.color,
        ),
        const SizedBox(width: Space.half),
        Text('Forwarded', style: AppText.tiny),
      ],
    ),
  );
}

class _Deleted extends StatelessWidget {
  const _Deleted({required this.time});

  final MessageTime time;

  @override
  Widget build(BuildContext context) {
    final color = time.ticks == null
        ? context.colors.soft
        : context.colors.onMineSoft;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.block_rounded, size: Sizes.iconSmall, color: color),
        const SizedBox(width: Space.half),
        Flexible(
          child: TextWithTime(
            text: 'This message was deleted',
            time: time,
            style: AppText.small.tint(color),
          ),
        ),
      ],
    );
  }
}

/// One to three emojis stand on the wall, without a bubble.
class _BareEmojis extends StatelessWidget {
  const _BareEmojis({
    required this.text,
    required this.time,
    required this.isMine,
    required this.onLongPress,
  });

  final String text;
  final MessageTime time;
  final bool isMine;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) => Align(
    alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
    child: GestureDetector(
      onLongPress: onLongPress,
      excludeFromSemantics: true,
      child: Column(
        crossAxisAlignment: isMine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Text(text, style: AppText.emoji),
          MessageTime(
            time: time.time,
            ticks: time.ticks,
            color: context.colors.soft,
          ),
        ],
      ),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/tempo.dart';
import 'package:last_seen_207/engine/transcript.dart';
import 'package:last_seen_207/features/chats/preview.dart';
import 'package:last_seen_207/shared/avatar.dart';
import 'package:last_seen_207/shared/dates.dart';

/// One chat in the list.
class ChatRow extends StatelessWidget {
  /// Creates the row.
  const ChatRow({super.key, required this.chat, required this.log});

  /// The chat.
  final String chat;

  /// What is in it.
  final ChatLog log;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final director = services.director;
    final colors = context.colors;
    final unread = countUnread(log, director.unseen(chat));
    final preview = Preview.of(log);
    final time = log.entries.isEmpty ? null : log.entries.last.time;
    final activity = director.activity;
    final isTyping =
        activity != null && activity.chat == chat && activity.person != null;
    final isGroup = director.story.chats[chat]!.isGroup;
    return InkWell(
      onTap: () => services.navigator.openChat(chat),
      child: Semantics(
        button: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.x2,
            vertical: Space.x1 + Space.half,
          ),
          child: Row(
            children: [
              Avatar.chat(context, chat, log, size: Sizes.avatarList),
              const SizedBox(width: Space.x2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            log.title,
                            style: AppText.strong,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (time != null) ...[
                          const SizedBox(width: Space.x1),
                          Text(
                            _when(context, time, director.storyTime),
                            style: AppText.tiny.tint(
                              unread > 0 ? colors.accent : colors.soft,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: Space.half / 2),
                    Row(
                      children: [
                        Expanded(
                          child: isTyping
                              ? Text(
                                  _doing(activity.doing),
                                  style: AppText.small.tint(colors.accent),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              : _PreviewLine(
                                  preview: preview,
                                  isGroup: isGroup,
                                  isUnread: unread > 0,
                                  ticks: log,
                                ),
                        ),
                        if (unread > 0) ...[
                          const SizedBox(width: Space.x1),
                          _Count(unread),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _when(BuildContext context, DateTime time, DateTime? now) {
    if (now == null || isSameDay(time, now)) return formatTime(context, time);
    final yesterday = now.subtract(const Duration(days: 1));
    return isSameDay(time, yesterday) ? 'Yesterday' : formatShortDay(time);
  }

  static String _doing(Doing doing) => switch (doing) {
    Doing.recording => 'recording audio…',
    Doing.sending => 'sending…',
    _ => 'typing…',
  };
}

class _PreviewLine extends StatelessWidget {
  const _PreviewLine({
    required this.preview,
    required this.isGroup,
    required this.isUnread,
    required this.ticks,
  });

  final Preview? preview;
  final bool isGroup;
  final bool isUnread;
  final ChatLog ticks;

  @override
  Widget build(BuildContext context) {
    final preview = this.preview;
    final colors = context.colors;
    if (preview == null) return Text('', style: AppText.small);
    final director = AppScope.read(context).director;
    final sender = isGroup && !preview.isMine && preview.sender != null
        ? director.story.words.fill(
            director.story.people[preview.sender]!.name,
            director.state,
          )
        : null;
    final color = isUnread ? colors.text : colors.soft;
    return Row(
      children: [
        if (preview.icon != null) ...[
          Icon(preview.icon, size: Sizes.iconSmall, color: color),
          const SizedBox(width: Space.half),
        ],
        Expanded(
          child: Text(
            [
              if (preview.isMine) 'You: ',
              if (sender != null) '$sender: ',
              preview.text,
            ].join(),
            style: (isUnread ? AppText.smallStrong : AppText.small).tint(color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// How many messages nobody has read yet.
class _Count extends StatelessWidget {
  const _Count(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: '$count unread',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minWidth: Space.x3),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.x1,
          vertical: Space.half / 2,
        ),
        decoration: BoxDecoration(
          color: colors.mine,
          borderRadius: BorderRadius.circular(Radii.large),
        ),
        child: Text(
          '$count',
          style: AppText.tinyStrong.tint(colors.onMine),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

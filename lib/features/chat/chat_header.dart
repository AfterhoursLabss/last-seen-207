import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/director.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/transcript.dart';
import 'package:last_seen_207/features/chat/typing_bubble.dart';
import 'package:last_seen_207/features/chats/preview.dart';
import 'package:last_seen_207/features/people/profile_screen.dart';
import 'package:last_seen_207/shared/avatar.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/dates.dart';

/// Who one is talking to, and what they are doing.
class ChatHeader extends StatelessWidget {
  /// Creates the header of [chat].
  const ChatHeader({super.key, required this.chat, required this.log});

  /// The chat.
  final String chat;

  /// What is in it.
  final ChatLog log;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final director = services.director;
    final colors = context.colors;
    final activity = director.activity;
    final isBusy =
        activity != null && activity.chat == chat && activity.person != null;
    final presence = _presence(context, director);
    final others = [
      for (final MapEntry(:key, :value) in director.transcript.chats.entries)
        if (key != chat && countUnread(value, director.unseen(key)) > 0) key,
    ].length;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemBars(colors),
      child: Material(
        color: colors.ground,
        child: SafeArea(
          bottom: false,
          child: ContentWidth(
            // Large letters would leave no room for the messages.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.5,
              child: Row(
                children: [
                  _Back(others: others),
                  Expanded(
                    child: Semantics(
                      button: true,
                      child: InkWell(
                        onTap: () =>
                            services.navigator.open(ProfileScreen(chat: chat)),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            0,
                            Space.x1,
                            Space.x2,
                            Space.x1,
                          ),
                          child: Row(
                            children: [
                              Avatar.chat(context, chat, log),
                              const SizedBox(width: Space.x1 + Space.half),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(log.title, style: AppText.strong),
                                    if (presence.isNotEmpty)
                                      Text(
                                        presence,
                                        style: AppText.small.tint(
                                          isBusy || presence == 'online'
                                              ? colors.accent
                                              : colors.soft,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _presence(BuildContext context, Director director) {
    final story = director.story;
    final info = story.chats[chat]!;
    final activity = director.activity;
    if (activity != null && activity.chat == chat && activity.person != null) {
      final doing = describeActivity(activity.doing);
      return info.isGroup
          ? '${director.nameOf(activity.person!)} is $doing'
          : doing;
    }
    if (info.isGroup) {
      // The members that have said something, and the player.
      final names = <String>{
        for (final entry in log.entries)
          if (entry is MessageEntry && entry.person != null)
            director.nameOf(entry.person!),
      };
      return [...names, 'You'].join(', ');
    }
    final said = log.presence;
    if (said != null) return director.fill(said);
    if (director.storyChat == chat &&
        director.waiting != Waiting.finished &&
        director.waiting != Waiting.dayEnd) {
      return 'online';
    }
    for (final entry in log.entries.reversed) {
      if (entry is! MessageEntry || entry.isMine) continue;
      final now = director.storyTime ?? entry.time;
      final time = formatTime(context, entry.time);
      if (isSameDay(now, entry.time)) return 'last seen today at $time';
      final yesterday = DateTime(now.year, now.month, now.day - 1);
      return isSameDay(yesterday, entry.time)
          ? 'last seen yesterday at $time'
          : 'last seen ${formatShortDay(entry.time)} at $time';
    }
    return '';
  }
}

/// Goes back to the list, and says in how many chats somebody is waiting.
class _Back extends StatelessWidget {
  const _Back({required this.others});

  final int others;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: others == 0 ? 'Back' : 'Back, $others unread chats',
    excludeSemantics: true,
    onTap: () => Navigator.of(context).maybePop(),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: () => Navigator.of(context).maybePop(),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: Sizes.tapTarget,
          minHeight: Sizes.tapTarget + Space.x1,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: Space.half),
            const Icon(Icons.arrow_back_rounded),
            if (others > 0) ...[
              const SizedBox(width: Space.half),
              Text(
                '$others',
                style: AppText.smallStrong.tint(context.colors.accent),
              ),
            ],
            const SizedBox(width: Space.half),
          ],
        ),
      ),
    ),
  );
}

/// How much is left of the three minutes: a thin line of light that gets
/// shorter with every message.
class NightBar extends StatelessWidget {
  /// Creates the line.
  const NightBar({super.key});

  @override
  Widget build(BuildContext context) {
    final director = AppScope.of(context).director;
    final time = director.storyTime;
    final colors = context.colors;
    final left = time == null
        ? 1.0
        : 1 - (((time.minute - 7) * 60 + time.second) / 180).clamp(0.0, 1.0);
    final seconds = (left * 180).round();
    return Semantics(
      label: 'Time left: ${seconds ~/ 60} minutes ${seconds % 60} seconds',
      child: SizedBox(
        height: Space.half,
        width: double.infinity,
        child: ColoredBox(
          color: colors.line,
          child: AnimatedFractionallySizedBox(
            duration: Motion.of(context, Motion.long),
            curve: Motion.curve,
            alignment: Alignment.centerLeft,
            widthFactor: left,
            child: ColoredBox(color: colors.moon),
          ),
        ),
      ),
    );
  }
}

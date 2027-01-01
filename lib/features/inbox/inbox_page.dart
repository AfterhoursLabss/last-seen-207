import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/story_player.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/features/call/missed_call_panel.dart';
import 'package:last_seen_207/features/chat/typing_indicator.dart';
import 'package:last_seen_207/features/chat/wait_panel.dart';
import 'package:last_seen_207/features/episodes/end_panel.dart';
import 'package:last_seen_207/features/shop/gem_chip.dart';
import 'package:last_seen_207/shared/avatar.dart';
import 'package:last_seen_207/shared/message_state.dart';
import 'package:last_seen_207/shared/previews.dart';
import 'package:last_seen_207/shared/tab_page.dart';

/// Every conversation, newest first.
class InboxPage extends StatelessWidget {
  /// Creates the page.
  const InboxPage({super.key});

  @override
  Widget build(BuildContext context) {
    final player = AppScope.of(context).player;
    final threads = player.threads;
    final now = _nowCard(player, threads);
    return TabPage(
      title: 'Messages',
      trailing: const GemChip(),
      child: threads.isEmpty
          ? const MessageState(
              icon: Icons.bedtime_outlined,
              title: 'No messages yet',
              text: 'Your phone is quiet. Give it a moment.',
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: Space.x3),
              children: [
                if (player.saveFailed) const _SaveWarning(),
                for (final summary in threads) _ThreadTile(summary: summary),
                ?now,
              ],
            ),
    );
  }

  /// What is going on, when it is not a chat that needs the player.
  Widget? _nowCard(StoryPlayer player, List<ThreadSummary> threads) {
    final missedCall = player.missedCall;
    final child = missedCall != null
        ? MissedCallPanel(call: missedCall)
        : switch (player.status) {
            final Waiting wait => WaitPanel(wait: wait),
            // The newest line can be the last one of the episode: read it first.
            final Ended ending when threads.firstOrNull?.unread == 0 =>
              EndPanel(ending: ending),
            _ => null,
          };
    if (child == null) return null;
    return Container(
      margin: const EdgeInsets.all(Space.x2),
      padding: const EdgeInsets.all(Space.x2),
      decoration: BoxDecoration(
        color: AppColors.dusk,
        borderRadius: BorderRadius.circular(Radii.card),
      ),
      child: child,
    );
  }
}

class _SaveWarning extends StatelessWidget {
  const _SaveWarning();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.x2, 0, Space.x2, Space.x2),
    child: Semantics(
      liveRegion: true,
      child: Row(
        children: [
          const Icon(Icons.save_outlined, color: AppColors.glowText),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Text(
              'Your progress could not be saved. Check that the phone has free '
              'space.',
              style: AppText.small.copyWith(color: AppColors.paper),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ThreadTile extends StatelessWidget {
  const _ThreadTile({required this.summary});

  final ThreadSummary summary;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final player = scope.player;
    final thread = summary.thread;
    final isUnread = summary.unread > 0;
    final typing = player.typing?.threadId == thread.id
        ? player.typing!.node
        : null;
    final needsReply = player.threadNeedingPlayer == thread.id;
    return InkWell(
      onTap: () => scope.navigator.openThread(thread.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.x2,
          vertical: Space.x1,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: Space.half),
              child: Avatar.thread(thread, player.story),
            ),
            const SizedBox(width: Space.x2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    // With large text the time goes below the name.
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: Space.x1,
                      children: [
                        Text(thread.title, style: AppText.bodyStrong),
                        Text(
                          formatMoment(
                            context,
                            summary.last.event.at,
                            player.engine.clock.now(),
                          ),
                          style: AppText.small,
                        ),
                      ],
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: typing != null
                            ? Text(
                                '${activityOf(typing)}…',
                                style: AppText.smallStrong,
                              )
                            : Text(
                                previewOf(
                                  summary.last,
                                  player.story,
                                  isGroup: thread.isGroup,
                                ),
                                style: isUnread
                                    ? AppText.small.copyWith(
                                        color: AppColors.paper,
                                      )
                                    : AppText.small,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                      ),
                      if (isUnread) _UnreadDot(count: summary.unread),
                    ],
                  ),
                  if (needsReply && typing == null)
                    Text('Waiting for you', style: AppText.smallStrong),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UnreadDot extends StatelessWidget {
  const _UnreadDot({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    label: count == 1 ? '1 unread message' : '$count unread messages',
    child: Container(
      width: Sizes.dot,
      height: Sizes.dot,
      margin: const EdgeInsets.only(left: Space.x2, top: Space.half),
      decoration: const BoxDecoration(
        color: AppColors.moon,
        shape: BoxShape.circle,
      ),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/story_player.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/features/call/missed_call_panel.dart';
import 'package:last_seen_207/features/chat/chat_strip.dart';
import 'package:last_seen_207/features/chat/message_list.dart';
import 'package:last_seen_207/features/chat/reply_panel.dart';
import 'package:last_seen_207/features/chat/typing_indicator.dart';
import 'package:last_seen_207/features/chat/wait_panel.dart';
import 'package:last_seen_207/features/episodes/end_panel.dart';
import 'package:last_seen_207/features/puzzle/puzzle_panel.dart';
import 'package:last_seen_207/shared/avatar.dart';
import 'package:last_seen_207/shared/bottom_panel.dart';
import 'package:last_seen_207/shared/previews.dart';
import 'package:last_seen_207/shared/smooth_size.dart';

/// One conversation.
class ChatScreen extends StatefulWidget {
  /// Creates the screen for a thread.
  const ChatScreen({super.key, required this.threadId});

  /// The thread to show.
  final String threadId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final StoryPlayer _player = AppScope.read(context).player;
  late final DateTime _openedAt;

  @override
  void initState() {
    super.initState();
    _openedAt = _player.engine.clock.now();
    // Marking the thread as read tells other widgets to rebuild, which is not
    // allowed while this one is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _player.openThread(widget.threadId);
    });
  }

  @override
  void dispose() {
    _player.closeThread(widget.threadId);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final player = scope.player;
    final thread = player.story.threads[widget.threadId]!;
    final elsewhere = _newElsewhere(player);
    final panel = _panel(player, elsewhere?.thread.id);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: Sizes.chatHeader,
        titleSpacing: 0,
        title: _ChatTitle(thread: thread),
      ),
      body: Column(
        children: [
          if (elsewhere != null)
            ChatStrip(
              title: elsewhere.thread.title,
              text: previewOf(
                elsewhere.last,
                player.story,
                isGroup: elsewhere.thread.isGroup,
              ),
              onTap: () => scope.navigator.openThread(elsewhere.thread.id),
            ),
          Expanded(child: MessageList(thread: thread)),
          SmoothSize(
            child:
                panel ?? SizedBox(height: MediaQuery.paddingOf(context).bottom),
          ),
        ],
      ),
    );
  }

  /// The other chat to read next, or null.
  ///
  /// What came in while this chat was open goes first, in the order it came, so
  /// that the story stays in order. Chats the player left unread before come
  /// after that.
  ThreadSummary? _newElsewhere(StoryPlayer player) {
    final unread = [
      for (final summary in player.threads.reversed)
        if (summary.thread.id != widget.threadId && summary.unread > 0) summary,
    ];
    return unread
            .where((summary) => summary.last.event.at.isAfter(_openedAt))
            .firstOrNull ??
        unread.firstOrNull;
  }

  /// Whether another chat has something unread that is newer than this chat.
  /// The end of an episode waits for it, as it can be the last line.
  bool _hasNewerElsewhere(StoryPlayer player) => player.threads
      .takeWhile((summary) => summary.thread.id != widget.threadId)
      .any((summary) => summary.unread > 0);

  /// What the player can do now, or null while the story is running.
  /// [newElsewhere] is the chat that the bar at the top leads to.
  Widget? _panel(StoryPlayer player, String? newElsewhere) {
    final status = player.status;
    final missedCall = player.missedCall;
    final threadId = switch (status) {
      AwaitingChoice(:final node) => node.threadId,
      AwaitingPuzzle(:final threadId) => threadId,
      Waiting(:final threadId) => threadId,
      _ => missedCall?.threadId,
    };
    if (threadId != null && threadId != widget.threadId) {
      if (threadId == newElsewhere) return null;
      final thread = player.story.threads[threadId]!;
      return SafeArea(
        top: false,
        child: ChatStrip(
          title: thread.title,
          text: status is Waiting
              ? status.node.label
              : missedCall != null
              ? 'You missed a call'
              : status is AwaitingPuzzle
              ? 'A puzzle is waiting for you'
              : 'Waiting for your reply',
          onTap: () => AppScope.read(context).navigator.openThread(threadId),
        ),
      );
    }
    if (missedCall != null) {
      return BottomPanel(child: MissedCallPanel(call: missedCall));
    }
    return switch (status) {
      AwaitingChoice() => BottomPanel(
        key: ValueKey(status.node.id),
        child: ReplyPanel(choice: status),
      ),
      AwaitingPuzzle() => BottomPanel(
        key: ValueKey(status.node.id),
        child: PuzzlePanel(status: status),
      ),
      Waiting() => BottomPanel(
        key: ValueKey(status.node.id),
        child: WaitPanel(wait: status),
      ),
      Ended() when !_hasNewerElsewhere(player) => BottomPanel(
        child: EndPanel(ending: status),
      ),
      _ => null,
    };
  }
}

/// Who the chat is with, and what they are doing.
class _ChatTitle extends StatelessWidget {
  const _ChatTitle({required this.thread});

  final ChatThread thread;

  @override
  Widget build(BuildContext context) {
    final player = AppScope.of(context).player;
    final status = _status(context, player);
    return Row(
      children: [
        Avatar.thread(thread, player.story),
        const SizedBox(width: Space.x2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                thread.title,
                style: AppText.bodyStrong,
                overflow: TextOverflow.ellipsis,
              ),
              if (status.isNotEmpty)
                Text(
                  status,
                  style: AppText.small,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ],
    );
  }

  String _status(BuildContext context, StoryPlayer player) {
    final typing = player.typing;
    if (typing != null && typing.threadId == thread.id) {
      final activity = '${activityOf(typing.node)}…';
      if (!thread.isGroup) return activity;
      return '${player.story.characters[typing.node.from]!.shortName} '
          'is $activity';
    }
    if (thread.isGroup) {
      return [
        for (final id in thread.members) player.story.characters[id]!.shortName,
        'You',
      ].join(', ');
    }
    final entries = player.entriesOf(thread.id);
    final isHere = switch (player.status) {
      AwaitingChoice(:final node) => node.threadId == thread.id,
      AwaitingPuzzle(:final threadId) => threadId == thread.id,
      Ready() => player.state.current!.events.lastOrNull?.threadId == thread.id,
      _ => false,
    };
    if (isHere) return 'online';
    for (final entry in entries.reversed) {
      if (entry.event.kind == EventKind.line && entry.from != null) {
        return 'last seen ${formatTime(context, entry.event.at)}';
      }
    }
    return '';
  }
}

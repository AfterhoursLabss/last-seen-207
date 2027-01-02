import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_navigator.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/director.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/features/call/call_screen.dart';
import 'package:last_seen_207/features/chats/preview.dart';
import 'package:last_seen_207/features/puzzles/puzzle_screen.dart';
import 'package:last_seen_207/features/story/day_end_screen.dart';
import 'package:last_seen_207/features/window/night_screen.dart';

/// What the player has to do before the story goes on.
final class NextStep {
  /// Creates a step.
  const NextStep({
    required this.icon,
    required this.title,
    required this.text,
    required this.action,
    required this.onPressed,
    this.chat,
  });

  /// A picture of it.
  final IconData icon;

  /// What it is.
  final String title;

  /// More about it.
  final String text;

  /// The words on the button.
  final String action;

  /// Does it.
  final VoidCallback onPressed;

  /// The chat it leads to, when it leads to a chat.
  final String? chat;

  /// The next step, or null while the story goes on by itself or waits for a
  /// reply in its chat.
  static NextStep? of(AppServices services) {
    final director = services.director;
    final navigator = services.navigator;
    final day = director.day;
    if (day == null) return null;
    switch (director.waiting) {
      case Waiting.nothing || Waiting.reply || Waiting.answer:
        return null;
      case Waiting.chat:
        final chat = director.waitingChat!;
        final title = director.titleOf(chat);
        final log = director.transcript.chats[chat];
        final isNew = director.unseen(chat) > 0;
        final preview = log == null || !isNew ? null : Preview.of(log);
        return NextStep(
          icon: Icons.chat_bubble_rounded,
          chat: chat,
          title: title,
          text: preview?.text ?? 'The story goes on here',
          action: 'Open $title',
          onPressed: () => navigator.openChat(chat),
        );
      case Waiting.puzzle:
        final node = director.node! as PuzzleNode;
        final number = director.solvedTonight + 1;
        return NextStep(
          icon: Icons.extension_rounded,
          title: node.puzzle.text.title,
          text: day.isSide ? 'A puzzle' : 'Puzzle $number of 3',
          action: 'Solve it',
          onPressed: () => navigator.open(PuzzleScreen(node: node)),
        );
      case Waiting.call:
        if (!director.hasToCall) return null;
        final node = director.node! as CallNode;
        final chat = node.chat!;
        final name = director.titleOf(chat);
        return NextStep(
          icon: node.isVideo ? Icons.videocam_rounded : Icons.call_rounded,
          title: name,
          text: node.isOutgoing
              ? (node.isVideo ? 'Video call' : 'Voice call')
              : 'You did not pick up',
          action: node.isOutgoing ? 'Call now' : 'Call back',
          onPressed: () => navigator.present(CallScreen(node: node)),
        );
      case Waiting.window:
        return NextStep(
          icon: Icons.nightlight_round,
          title: '2:06 AM',
          text: 'The phone lies in front of you.',
          action: 'Wait for 2:07',
          onPressed: () => navigator.present(
            NightScreen(node: director.node! as WindowNode),
          ),
        );
      case Waiting.dayEnd:
        return NextStep(
          icon: Icons.bedtime_rounded,
          title: day.isSide ? 'That was it' : 'Day ${day.number} is over',
          text: day.title,
          action: day.isSide ? 'Close this story' : 'Close the day',
          onPressed: () =>
              navigator.present(DayEndScreen(node: director.node! as EndNode)),
        );
      case Waiting.finished:
        if (day.isSide) {
          return NextStep(
            icon: Icons.auto_stories_rounded,
            title: day.title,
            text: 'This side story is over.',
            action: 'Back to the story',
            onPressed: () => _leaveSide(services),
          );
        }
        final next = director.nextDay;
        if (next == null) {
          return NextStep(
            icon: Icons.auto_stories_rounded,
            title: 'The story is told',
            text: 'Every day can be played again.',
            action: 'See all days',
            onPressed: () => navigator.openHome(HomeTab.story),
          );
        }
        final following = director.story.days[next]!;
        return NextStep(
          icon: Icons.wb_twilight_rounded,
          title: 'Day ${following.number}',
          text: following.title,
          action: 'Start day ${following.number}',
          onPressed: () {
            navigator.openHome(HomeTab.chats);
            director.begin(next);
          },
        );
    }
  }

  static void _leaveSide(AppServices services) {
    final director = services.director;
    services.navigator.openHome(HomeTab.story);
    final main = director.lastMainDay;
    if (main != null) director.begin(main);
  }
}

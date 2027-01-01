import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/features/puzzle/puzzle_screen.dart';

/// Leads from the chat to a puzzle.
class PuzzlePanel extends StatelessWidget {
  /// Creates the panel.
  const PuzzlePanel({super.key, required this.status});

  /// The puzzle that is waiting.
  final AwaitingPuzzle status;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(status.puzzle.title, style: AppText.bodyStrong),
      const SizedBox(height: Space.half),
      Text('Everything you need is in your chats.', style: AppText.small),
      const SizedBox(height: Space.x2),
      FilledButton(
        onPressed: () =>
            AppScope.read(context).navigator.open(PuzzleScreen(status: status)),
        child: const Text('Work it out', textAlign: TextAlign.center),
      ),
    ],
  );
}

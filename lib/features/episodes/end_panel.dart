import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/features/episodes/episode_end_screen.dart';

/// Leads from the last message to the end of the episode.
class EndPanel extends StatelessWidget {
  /// Creates the panel.
  const EndPanel({super.key, required this.ending});

  /// How the episode ended.
  final Ended ending;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'This is where Episode ${ending.episode.number} ends.',
        style: AppText.small,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: Space.x1),
      FilledButton(
        onPressed: () => AppScope.read(
          context,
        ).navigator.open(EpisodeEndScreen(episode: ending.episode)),
        child: const Text('Continue'),
      ),
    ],
  );
}

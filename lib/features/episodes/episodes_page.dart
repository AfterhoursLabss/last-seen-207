import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_navigator.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/features/episodes/episode_end_screen.dart';
import 'package:last_seen_207/shared/tab_page.dart';

/// Every episode, and where the player stands in each.
class EpisodesPage extends StatelessWidget {
  /// Creates the page.
  const EpisodesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final player = AppScope.of(context).player;
    return TabPage(
      title: 'Episodes',
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          Space.x2,
          Space.half,
          Space.x2,
          Space.x3,
        ),
        itemCount: player.story.episodes.length,
        separatorBuilder: (_, _) => const SizedBox(height: Space.x2),
        itemBuilder: (context, index) => _EpisodeCard(
          episode: player.story.episodes[index],
          status: player.engine.episodeStatus(
            player.state,
            player.story.episodes[index],
          ),
        ),
      ),
    );
  }
}

class _EpisodeCard extends StatelessWidget {
  const _EpisodeCard({required this.episode, required this.status});

  final Episode episode;
  final EpisodeStatus status;

  @override
  Widget build(BuildContext context) {
    final isLocked = status == EpisodeStatus.locked;
    final (icon, words) = switch (status) {
      EpisodeStatus.locked => (
        Icons.lock_outline_rounded,
        'Opens when Episode ${episode.number - 1} is finished',
      ),
      EpisodeStatus.available => (Icons.play_arrow_rounded, 'Ready to start'),
      EpisodeStatus.playing => (Icons.more_horiz_rounded, 'Playing now'),
      EpisodeStatus.finished => (Icons.check_rounded, 'Finished'),
    };
    return Container(
      padding: const EdgeInsets.all(Space.x2),
      decoration: BoxDecoration(
        color: isLocked ? AppColors.ink : AppColors.dusk,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: isLocked ? AppColors.line : AppColors.dusk),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Episode ${episode.number}', style: AppText.small),
          Semantics(
            header: true,
            child: Text(episode.title, style: AppText.title),
          ),
          const SizedBox(height: Space.x1),
          Text(
            episode.summary,
            style: AppText.body.copyWith(color: AppColors.mist),
          ),
          const SizedBox(height: Space.x2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: Space.half / 2),
                child: Icon(
                  icon,
                  size: Sizes.iconSmall,
                  color: AppColors.glowText,
                ),
              ),
              const SizedBox(width: Space.x1),
              Expanded(child: Text(words, style: AppText.smallStrong)),
            ],
          ),
          ..._actions(context),
        ],
      ),
    );
  }

  List<Widget> _actions(BuildContext context) {
    final scope = AppScope.read(context);
    final button = switch (status) {
      EpisodeStatus.locked => null,
      EpisodeStatus.available => FilledButton(
        onPressed: () {
          scope.navigator.openHome(HomeTab.messages);
          scope.player.startEpisode(episode.id);
        },
        child: Text('Start Episode ${episode.number}'),
      ),
      EpisodeStatus.playing => FilledButton(
        style: quietButtonStyle,
        onPressed: () {
          final threadId =
              scope.player.threadNeedingPlayer ??
              scope.player.state.current!.events.lastOrNull?.threadId;
          if (threadId == null) {
            scope.navigator.openHome(HomeTab.messages);
          } else {
            scope.navigator.openThread(threadId);
          }
        },
        child: const Text('Continue'),
      ),
      EpisodeStatus.finished => OutlinedButton(
        onPressed: () =>
            scope.navigator.open(EpisodeEndScreen(episode: episode)),
        child: const Text('See how it ended'),
      ),
    };
    if (button == null) return const [];
    return [
      const SizedBox(height: Space.x2),
      SizedBox(width: double.infinity, child: button),
    ];
  }
}

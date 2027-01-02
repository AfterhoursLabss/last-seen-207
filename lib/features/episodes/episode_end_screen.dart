import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_navigator.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/engine/story_node.dart';
import 'package:last_seen_207/features/settings/notification_offer.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/scroll_area.dart';

/// The cliffhanger, and the way to the next episode.
class EpisodeEndScreen extends StatelessWidget {
  /// Creates the screen for a finished [episode].
  const EpisodeEndScreen({super.key, required this.episode});

  /// The episode that ended.
  final Episode episode;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final player = scope.player;
    final nodeId = player.state.progressIn(episode.id)?.nodeId;
    final ending = episode.nodes[nodeId];
    final cliffhanger = ending is EndNode ? ending.cliffhanger : '';
    final nextId = ending is EndNode ? ending.nextEpisode : null;
    final next = nextId == null ? null : player.story.episode(nextId);
    final canStart =
        next != null &&
        player.engine.episodeStatus(player.state, next) ==
            EpisodeStatus.available;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: ContentWidth(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: ScrollArea(
                    padding: const EdgeInsets.symmetric(horizontal: Space.x2),
                    child: Column(
                      children: [
                        Text(
                          'End of Episode ${episode.number}',
                          style: AppText.small,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: Space.x2),
                        Semantics(
                          header: true,
                          child: Text(
                            cliffhanger,
                            style: AppText.statement,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        if (next == null) ...[
                          const SizedBox(height: Space.x3),
                          Text(
                            'The next episode is still being written. '
                            'Your chats and evidence stay here.',
                            style: AppText.body.copyWith(color: AppColors.mist),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: Space.x4),
                        const NotificationOffer(),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(Space.x2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (canStart)
                      FilledButton(
                        onPressed: () {
                          scope.navigator.openHome(HomeTab.messages);
                          player.startEpisode(next.id);
                        },
                        child: Text(
                          'Start Episode ${next.number}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    const SizedBox(height: Space.x1),
                    TextButton(
                      onPressed: () =>
                          scope.navigator.openHome(HomeTab.messages),
                      child: const Text('Back to messages'),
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
}

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/previews.dart';

/// One clue: what it says, and where it came from.
class EvidenceScreen extends StatelessWidget {
  /// Creates the screen.
  const EvidenceScreen({super.key, required this.clue});

  /// The clue.
  final EvidenceItem clue;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final player = scope.player;
    final entry = player.entryOfEvidence(clue.id);
    return Scaffold(
      appBar: AppBar(title: const Text('Evidence')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.x3),
          child: ContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Icon(
                    Icons.push_pin_rounded,
                    size: Space.x4,
                    color: AppColors.moon,
                  ),
                ),
                const SizedBox(height: Space.x2),
                Semantics(
                  header: true,
                  child: Text(clue.title, style: AppText.statement),
                ),
                const SizedBox(height: Space.x2),
                Text(clue.description, style: AppText.body),
                if (entry != null) ...[
                  const SizedBox(height: Space.x3),
                  const Divider(),
                  const SizedBox(height: Space.x2),
                  Text(
                    'From the chat "'
                    '${player.story.threads[entry.event.threadId]!.title}", '
                    'Episode ${entry.episode.number}, '
                    '${formatMoment(context, entry.event.at, player.engine.clock.now())}',
                    style: AppText.small,
                  ),
                  const SizedBox(height: Space.x2),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton(
                      onPressed: () {
                        final threadId = entry.event.threadId;
                        if (player.isOpen(threadId)) {
                          scope.navigator.backToThread(threadId);
                        } else {
                          scope.navigator.openThread(threadId);
                        }
                      },
                      child: const Text('Open the chat'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

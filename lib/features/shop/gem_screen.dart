import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/gems.dart';

/// The gem balance, what gems are for, and free test gems.
///
/// There are no purchases in this version.
class GemScreen extends StatelessWidget {
  /// Creates the screen.
  const GemScreen({super.key});

  /// How many test gems one tap adds.
  static const int testGems = 10;

  @override
  Widget build(BuildContext context) {
    final player = AppScope.of(context).player;
    return Scaffold(
      appBar: AppBar(title: const Text('Gems')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.x3),
          child: ContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: Space.x2),
                Semantics(
                  label: 'You have ${gemCount(player.gems)}',
                  liveRegion: true,
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      const Icon(
                        Icons.diamond_outlined,
                        size: Space.x4,
                        color: AppColors.glowText,
                      ),
                      const SizedBox(height: Space.x1),
                      Text('${player.gems}', style: AppText.display),
                      Text(
                        player.gems == 1 ? 'gem' : 'gems',
                        style: AppText.small,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.x4),
                Text(
                  'Gems open extra scenes and hints, and let you skip a wait. '
                  'You never need them to reach the end of the story.',
                  style: AppText.body,
                ),
                const SizedBox(height: Space.x4),
                FilledButton(
                  onPressed: () => player.addTestGems(testGems),
                  child: Text(
                    'Add ${gemCount(testGems)} for testing',
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: Space.x2),
                Text(
                  'This is a test version. Gems are free here, and nothing can '
                  'be bought.',
                  style: AppText.small,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

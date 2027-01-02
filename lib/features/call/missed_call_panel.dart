import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story_node.dart';

/// Lets the player take a call they left for later.
class MissedCallPanel extends StatelessWidget {
  /// Creates the panel.
  const MissedCallPanel({super.key, required this.call});

  /// The call.
  final CallNode call;

  @override
  Widget build(BuildContext context) {
    final player = AppScope.read(context).player;
    final name = player.story.characters[call.from]!.shortName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('You missed a call from $name.', style: AppText.bodyStrong),
        const SizedBox(height: Space.x2),
        FilledButton.icon(
          onPressed: player.returnCall,
          icon: const Icon(Icons.call_rounded),
          label: const Text('Call back'),
        ),
      ],
    );
  }
}

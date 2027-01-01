import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/story_player.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/features/evidence/evidence_screen.dart';
import 'package:last_seen_207/shared/message_state.dart';
import 'package:last_seen_207/shared/tab_page.dart';

/// The Evidence Board: every clue the player has, newest first.
class EvidencePage extends StatefulWidget {
  /// Creates the page.
  const EvidencePage({super.key});

  @override
  State<EvidencePage> createState() => _EvidencePageState();
}

class _EvidencePageState extends State<EvidencePage> {
  /// Clues from this position on are marked as new while the page is open.
  late final int _firstNew;

  @override
  void initState() {
    super.initState();
    final player = AppScope.read(context).player;
    _firstNew = player.state.evidence.length - player.newEvidence;
  }

  @override
  Widget build(BuildContext context) {
    final player = AppScope.of(context).player;
    if (player.newEvidence > 0) {
      // Not now, because it tells this widget to build again.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) player.markEvidenceSeen();
      });
    }
    final ids = player.state.evidence.toList();
    return TabPage(
      title: 'Evidence',
      child: ids.isEmpty
          ? const MessageState(
              icon: Icons.push_pin_outlined,
              title: 'No clues yet',
              text:
                  'When someone tells you something that matters, it is kept '
                  'here.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                Space.x2,
                Space.x1,
                Space.x2,
                Space.x3,
              ),
              itemCount: ids.length,
              separatorBuilder: (_, _) => const SizedBox(height: Space.x1),
              itemBuilder: (context, row) {
                final index = ids.length - 1 - row;
                return _ClueCard(
                  clue: player.story.evidence[ids[index]]!,
                  player: player,
                  isNew: index >= _firstNew,
                );
              },
            ),
    );
  }
}

class _ClueCard extends StatelessWidget {
  const _ClueCard({
    required this.clue,
    required this.player,
    required this.isNew,
  });

  final EvidenceItem clue;
  final StoryPlayer player;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final episode = player.entryOfEvidence(clue.id)?.episode;
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.dusk,
        borderRadius: BorderRadius.circular(Radii.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () =>
              AppScope.read(context).navigator.open(EvidenceScreen(clue: clue)),
          child: Padding(
            padding: const EdgeInsets.all(Space.x2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    if (isNew) 'New',
                    if (episode != null) 'Episode ${episode.number}',
                  ].join(' · '),
                  style: isNew ? AppText.smallStrong : AppText.small,
                ),
                const SizedBox(height: Space.half),
                Text(clue.title, style: AppText.bodyStrong),
                const SizedBox(height: Space.half),
                Text(
                  clue.description,
                  style: AppText.small,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

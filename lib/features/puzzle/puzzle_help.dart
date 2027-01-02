import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/shared/gems.dart';

/// Hints, one at a time, and the way out of a puzzle.
class PuzzleHelp extends StatelessWidget {
  /// Creates the help.
  const PuzzleHelp({
    super.key,
    required this.status,
    required this.onHint,
    required this.onSkip,
  });

  /// The puzzle, its tries and its hints.
  final AwaitingPuzzle status;

  /// Asks for the next hint.
  final VoidCallback onHint;

  /// Skips the puzzle.
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final puzzle = status.puzzle;
    final left = status.attemptsUntilSkip;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < status.hintsShown; i++) ...[
          _Hint(
            heading: 'Hint ${i + 1} of ${puzzle.hints.length}',
            text: puzzle.hints[i],
            isNewest: i == status.hintsShown - 1,
          ),
          const SizedBox(height: Space.x1),
        ],
        if (status.hasMoreHints) ...[
          _HintButton(
            label: status.hintsShown == 0 ? 'Show a hint' : 'Show another hint',
            cost: puzzle.hintCostGems,
            onPressed: onHint,
          ),
          const SizedBox(height: Space.x1),
        ],
        if (status.canSkip)
          TextButton(
            onPressed: onSkip,
            child: const Text('Skip this puzzle', textAlign: TextAlign.center),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.x1),
            child: Text(
              left == 1
                  ? 'Stuck? After 1 more wrong try you can skip it.'
                  : 'Stuck? After $left wrong tries you can skip it.',
              style: AppText.small,
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({
    required this.heading,
    required this.text,
    required this.isNewest,
  });

  final String heading;
  final String text;
  final bool isNewest;

  @override
  Widget build(BuildContext context) => Semantics(
    // Read out when it appears.
    liveRegion: isNewest,
    child: Container(
      padding: const EdgeInsets.all(Space.x2),
      decoration: BoxDecoration(
        color: AppColors.dusk,
        borderRadius: BorderRadius.circular(Radii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(heading, style: AppText.small),
          const SizedBox(height: Space.half),
          Text(text, style: AppText.body),
        ],
      ),
    ),
  );
}

class _HintButton extends StatelessWidget {
  const _HintButton({
    required this.label,
    required this.cost,
    required this.onPressed,
  });

  final String label;
  final int cost;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    label: cost == 0 ? '$label, free' : '$label for ${gemCount(cost)}',
    button: true,
    excludeSemantics: true,
    onTap: onPressed,
    child: OutlinedButton(
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label, textAlign: TextAlign.center)),
          if (cost > 0) ...[const SizedBox(width: Space.x1), GemAmount(cost)],
        ],
      ),
    ),
  );
}

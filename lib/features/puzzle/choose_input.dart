import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/puzzle.dart';

/// A list to pick one answer from.
class ChooseInput extends StatelessWidget {
  /// Creates the input.
  const ChooseInput({
    super.key,
    required this.puzzle,
    required this.optionId,
    required this.onChanged,
  });

  /// The puzzle.
  final ChoosePuzzle puzzle;

  /// The picked option, or an empty string.
  final String optionId;

  /// Called with the picked option's id.
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, option) in puzzle.options.indexed) ...[
        if (index > 0) const SizedBox(height: Space.x1),
        _Option(
          text: option.text,
          isPicked: option.id == optionId,
          onTap: () => onChanged(option.id),
        ),
      ],
    ],
  );
}

class _Option extends StatelessWidget {
  const _Option({
    required this.text,
    required this.isPicked,
    required this.onTap,
  });

  final String text;
  final bool isPicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(Radii.card));
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isPicked,
      child: Material(
        color: isPicked ? AppColors.liquid : AppColors.dusk,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: isPicked ? AppColors.glowText : AppColors.line,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Space.x2),
            child: Row(
              children: [
                Icon(
                  isPicked
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: isPicked ? AppColors.paper : AppColors.glowText,
                ),
                const SizedBox(width: Space.x2),
                Expanded(child: Text(text, style: AppText.body)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

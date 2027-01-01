import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/features/shop/spend_sheets.dart';
import 'package:last_seen_207/shared/gems.dart';

/// The replies the player can send.
class ReplyPanel extends StatelessWidget {
  /// Creates the panel.
  const ReplyPanel({super.key, required this.choice});

  /// The choice to make.
  final AwaitingChoice choice;

  Future<void> _pick(BuildContext context, int index) async {
    final player = AppScope.read(context).player;
    final option = choice.options[index].option;
    final cost = option.gemCost;
    if (cost > player.gems) {
      return showNotEnoughGems(
        context,
        cost: cost,
        instead: 'You can also pick a free reply.',
      );
    }
    if (cost > 0) {
      final agreed = await confirmSpending(
        context,
        reply: option.text,
        cost: cost,
        balance: player.gems,
      );
      if (!agreed) return;
    }
    player.reply(choice.node.id, index);
  }

  @override
  Widget build(BuildContext context) {
    final prompt = choice.node.prompt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (prompt != null)
          Padding(
            padding: const EdgeInsets.only(
              left: Space.half,
              right: Space.half,
              bottom: Space.x1,
            ),
            child: Text(prompt, style: AppText.small),
          ),
        for (final (index, option) in choice.options.indexed) ...[
          if (index > 0) const SizedBox(height: Space.x1),
          _OptionButton(state: option, onPressed: () => _pick(context, index)),
        ],
      ],
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({required this.state, required this.onPressed});

  final OptionState state;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final option = state.option;
    final isPremium = option.gemCost > 0;
    final hint = option.lockedHint;
    const shape = BorderRadius.all(Radius.circular(Radii.card));
    final textColor = state.isLocked ? AppColors.mist : AppColors.paper;
    return Semantics(
      button: true,
      enabled: !state.isLocked,
      child: Material(
        color: state.isLocked ? AppColors.ink : AppColors.liquid,
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: isPremium && !state.isLocked
              ? const BorderSide(color: AppColors.glow)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: shape,
          onTap: state.isLocked ? null : onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.x2,
                vertical: Space.x1,
              ),
              child: Row(
                children: [
                  if (state.isLocked) ...[
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: Sizes.iconSmall,
                      color: AppColors.mist,
                      semanticLabel: 'Locked',
                    ),
                    const SizedBox(width: Space.x1),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          option.text,
                          style: AppText.body.copyWith(color: textColor),
                        ),
                        if (state.isLocked)
                          Text(
                            hint ?? 'You cannot say this yet.',
                            style: AppText.small,
                          ),
                      ],
                    ),
                  ),
                  if (isPremium) ...[
                    const SizedBox(width: Space.x1),
                    GemAmount(option.gemCost, color: textColor),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

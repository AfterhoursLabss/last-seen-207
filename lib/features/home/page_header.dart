import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/features/premium/premium_screen.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/gem_icon.dart';

/// The title of a tab, and how many gems there are.
class PageHeader extends StatelessWidget {
  /// Creates the header.
  const PageHeader({super.key, required this.title});

  /// The title.
  final String title;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: ContentWidth(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.x2,
          Space.x2,
          Space.x1,
          Space.x1,
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: AppText.statement),
              ),
            ),
            const GemChip(),
          ],
        ),
      ),
    ),
  );
}

/// The gems of the player. It leads to the shop.
class GemChip extends StatelessWidget {
  /// Creates the chip.
  const GemChip({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final wallet = services.director.state.wallet;
    final colors = context.colors;
    return Semantics(
      button: true,
      label: wallet.hasPass
          ? '${wallet.gems} gems, premium'
          : '${wallet.gems} gems',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.large),
        onTap: () => services.navigator.open(const PremiumScreen()),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: Sizes.tapTarget,
            minWidth: Sizes.tapTarget,
          ),
          padding: const EdgeInsets.symmetric(horizontal: Space.x1),
          alignment: Alignment.center,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.x1 + Space.half,
              vertical: Space.half,
            ),
            decoration: BoxDecoration(
              color: colors.quiet,
              borderRadius: BorderRadius.circular(Radii.large),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GemIcon(
                  color: wallet.hasPass ? colors.moonText : colors.onQuiet,
                ),
                const SizedBox(width: Space.half),
                Text(
                  '${wallet.gems}',
                  style: AppText.smallStrong.tint(colors.onQuiet),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

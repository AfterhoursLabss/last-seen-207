import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/features/shop/gem_screen.dart';
import 'package:last_seen_207/shared/gems.dart';

/// How many gems the player has. Opens the gem screen.
class GemChip extends StatelessWidget {
  /// Creates the chip.
  const GemChip({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    void open() => scope.navigator.open(const GemScreen());
    return Semantics(
      label: 'You have ${gemCount(scope.player.gems)}',
      button: true,
      excludeSemantics: true,
      onTap: open,
      child: InkWell(
        onTap: open,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: Sizes.tapTarget,
            minHeight: Sizes.tapTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.x1),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: GemAmount(scope.player.gems),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// "1 gem" or "3 gems".
String gemCount(int amount) => amount == 1 ? '1 gem' : '$amount gems';

/// A gem icon with an amount, such as a price.
class GemAmount extends StatelessWidget {
  /// Creates the amount.
  const GemAmount(this.amount, {super.key, this.color = AppColors.paper});

  /// How many gems.
  final int amount;

  /// The colour of the icon and the number.
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: gemCount(amount),
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.diamond_outlined, size: Sizes.iconSmall, color: color),
        const SizedBox(width: Space.half),
        Text('$amount', style: AppText.smallStrong.copyWith(color: color)),
      ],
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/features/shop/gem_screen.dart';
import 'package:last_seen_207/shared/confirm_sheet.dart';
import 'package:last_seen_207/shared/gems.dart';

/// Asks before gems are spent on a reply. True when the player agrees.
Future<bool> confirmSpending(
  BuildContext context, {
  required String reply,
  required int cost,
  required int balance,
}) => confirm(
  context,
  title: 'Use ${gemCount(cost)}?',
  text:
      'To say: "$reply"\n\n'
      'You have ${gemCount(balance)}, and ${balance - cost} after this.',
  action: 'Use ${gemCount(cost)}',
);

/// Says that there are too few gems, what to do without them, and where to get
/// more.
Future<void> showNotEnoughGems(
  BuildContext context, {
  required int cost,
  required String instead,
}) async {
  final scope = AppScope.read(context);
  final wantsGems = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SheetBody(
      title: 'Not enough gems',
      text:
          'This costs ${gemCount(cost)}, and you have '
          '${gemCount(scope.player.gems)}. $instead',
      actions: [
        FilledButton(
          style: quietButtonStyle,
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Get gems'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Not now'),
        ),
      ],
    ),
  );
  if (wantsGems ?? false) scope.navigator.open(const GemScreen());
}

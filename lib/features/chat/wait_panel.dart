import 'dart:async';

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/features/shop/spend_sheets.dart';
import 'package:last_seen_207/shared/gems.dart';

/// "4:00", "1:05:00". Rounds up, so it never says 0:00 while there is time
/// left.
String formatCountdown(Duration left) {
  final total = left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  final hours = total ~/ 3600;
  final minutes = total ~/ 60 % 60;
  final seconds = (total % 60).toString().padLeft(2, '0');
  if (hours == 0) return '$minutes:$seconds';
  return '$hours:${minutes.toString().padLeft(2, '0')}:$seconds';
}

/// The same as words, for screen readers.
String describeCountdown(Duration left) {
  final total = left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  String unit(int amount, String name) =>
      amount == 1 ? '1 $name' : '$amount ${name}s';
  final parts = [
    if (total ~/ 3600 > 0) unit(total ~/ 3600, 'hour'),
    if (total ~/ 60 % 60 > 0) unit(total ~/ 60 % 60, 'minute'),
    if (total % 60 > 0 || total == 0) unit(total % 60, 'second'),
  ];
  return '${parts.join(' ')} left';
}

/// A wait in real time: what is going on, how long it takes, and a way to skip
/// it.
class WaitPanel extends StatefulWidget {
  /// Creates the panel.
  const WaitPanel({super.key, required this.wait});

  /// The wait.
  final Waiting wait;

  @override
  State<WaitPanel> createState() => _WaitPanelState();
}

class _WaitPanelState extends State<WaitPanel> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  void _skip() {
    final result = AppScope.read(context).player.skipWait(widget.wait.node.id);
    if (result case NotEnoughGems(:final cost)) {
      unawaited(
        showNotEnoughGems(
          context,
          cost: cost,
          instead: 'You can also wait. The story goes on by itself.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final engine = AppScope.of(context).player.engine;
    final left = widget.wait.until.difference(engine.clock.now());
    final cost = engine.rules.skipWaitGems;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.wait.node.label, style: AppText.bodyStrong),
        const SizedBox(height: Space.half),
        Text('You can close the app in the meantime.', style: AppText.small),
        const SizedBox(height: Space.x1),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Space.x2,
          runSpacing: Space.x1,
          children: [
            Semantics(
              label: describeCountdown(left),
              excludeSemantics: true,
              child: Text(formatCountdown(left), style: AppText.countdown),
            ),
            Semantics(
              label: 'Skip the wait for ${gemCount(cost)}',
              button: true,
              excludeSemantics: true,
              onTap: _skip,
              child: OutlinedButton(
                onPressed: _skip,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Flexible(child: Text('Skip')),
                    const SizedBox(width: Space.x1),
                    GemAmount(cost),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

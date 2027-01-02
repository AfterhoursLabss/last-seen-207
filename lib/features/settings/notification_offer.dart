import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// Offers notifications once, at a moment when it is clear what they are for.
class NotificationOffer extends StatefulWidget {
  /// Creates the offer.
  const NotificationOffer({super.key});

  @override
  State<NotificationOffer> createState() => _NotificationOfferState();
}

class _NotificationOfferState extends State<NotificationOffer> {
  String? _answer;

  /// Only true while quiet hours are on.
  String get _nights => AppScope.read(context).settings.value.quietHours.isOn
      ? ' Nights stay quiet.'
      : '';

  Future<void> _accept() async {
    final isOn = await AppScope.read(context).notifications.turnOn();
    if (!mounted) return;
    setState(
      () => _answer = isOn
          ? 'Notifications are on.$_nights'
          : 'Notifications are off. You can turn them on in the settings.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final center = AppScope.of(context).notifications;
    final answer = _answer;
    if (answer != null) {
      return Semantics(
        liveRegion: true,
        child: Text(answer, style: AppText.small, textAlign: TextAlign.center),
      );
    }
    if (!center.shouldOffer) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(Space.x2),
      decoration: BoxDecoration(
        color: AppColors.dusk,
        borderRadius: BorderRadius.circular(Radii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Know when someone writes?', style: AppText.bodyStrong),
          const SizedBox(height: Space.half),
          Text(
            'People in the story need time to answer. A notification tells you '
            'when they do.$_nights',
            style: AppText.small,
          ),
          const SizedBox(height: Space.x2),
          OutlinedButton(
            onPressed: _accept,
            child: const Text(
              'Turn on notifications',
              textAlign: TextAlign.center,
            ),
          ),
          TextButton(
            onPressed: center.declineOffer,
            child: const Text('No thanks', textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

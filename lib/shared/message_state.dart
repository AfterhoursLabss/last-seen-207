import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/shared/content_width.dart';

/// Says why there is nothing to see, and what to do about it.
class MessageState extends StatelessWidget {
  /// Creates the message.
  const MessageState({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.actions = const [],
  });

  /// A picture of what is missing.
  final IconData icon;

  /// The short version.
  final String title;

  /// The longer one.
  final String text;

  /// What the player can do.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(Space.x4),
      child: ContentWidth(
        child: Column(
          children: [
            Icon(icon, size: Space.x6, color: context.colors.accent),
            const SizedBox(height: Space.x2),
            Text(title, style: AppText.heading, textAlign: TextAlign.center),
            const SizedBox(height: Space.x1),
            Text(
              text,
              style: AppText.body.tint(context.colors.soft),
              textAlign: TextAlign.center,
            ),
            for (final action in actions) ...[
              const SizedBox(height: Space.x2),
              action,
            ],
          ],
        ),
      ),
    ),
  );
}

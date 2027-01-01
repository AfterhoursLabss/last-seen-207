import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// A calm full-screen message, for empty and error states.
class MessageState extends StatelessWidget {
  /// Creates the message.
  const MessageState({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.actions = const [],
  });

  /// A picture of the situation.
  final IconData icon;

  /// What is going on.
  final String title;

  /// What it means, or what to do.
  final String text;

  /// Buttons, from most to least important.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      padding: const EdgeInsets.all(Space.x3),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: (constraints.maxHeight - 2 * Space.x3).clamp(
            0,
            double.infinity,
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Sizes.maxContentWidth),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: Space.x6, color: AppColors.glow),
                const SizedBox(height: Space.x3),
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: AppText.heading,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: Space.x1),
                Text(
                  text,
                  style: AppText.body.copyWith(color: AppColors.mist),
                  textAlign: TextAlign.center,
                ),
                if (actions.isNotEmpty) const SizedBox(height: Space.x3),
                for (final action in actions)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.x1),
                    child: SizedBox(width: double.infinity, child: action),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

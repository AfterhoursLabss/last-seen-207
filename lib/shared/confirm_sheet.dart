import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// Asks before something that cannot be undone. True when the player agrees.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String text,
  required String action,
}) async {
  final agreed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SheetBody(
      title: title,
      text: text,
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action, textAlign: TextAlign.center),
        ),
        FilledButton(
          style: quietButtonStyle,
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
  return agreed ?? false;
}

/// The inside of a bottom sheet: a heading, a text and some buttons.
class SheetBody extends StatelessWidget {
  /// Creates the content.
  const SheetBody({
    super.key,
    required this.title,
    required this.text,
    required this.actions,
  });

  /// The heading.
  final String title;

  /// The text.
  final String text;

  /// The buttons, top to bottom.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(Space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(header: true, child: Text(title, style: AppText.heading)),
          const SizedBox(height: Space.x1),
          Text(text, style: AppText.body.copyWith(color: AppColors.mist)),
          const SizedBox(height: Space.x3),
          for (final (index, action) in actions.indexed) ...[
            if (index > 0) const SizedBox(height: Space.x1),
            action,
          ],
        ],
      ),
    ),
  );
}

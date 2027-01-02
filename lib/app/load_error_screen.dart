import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/shared/confirm_sheet.dart';
import 'package:last_seen_207/shared/message_state.dart';

/// What could not be loaded.
enum LoadError {
  /// A story file is missing or broken.
  story,

  /// The save is damaged, or from a newer version of the app.
  save,
}

/// Says what went wrong while loading, and offers a way on.
class LoadErrorScreen extends StatelessWidget {
  /// Creates the screen.
  const LoadErrorScreen({
    super.key,
    required this.error,
    required this.onRetry,
    required this.onStartOver,
  });

  /// What went wrong.
  final LoadError error;

  /// Tries again.
  final VoidCallback onRetry;

  /// Deletes the save and tries again.
  final VoidCallback onStartOver;

  Future<void> _startOver(BuildContext context) async {
    final agreed = await confirm(
      context,
      title: 'Delete the save?',
      text: 'The story starts again from Episode 1. This cannot be undone.',
      action: 'Delete and start over',
    );
    if (agreed) onStartOver();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: switch (error) {
        LoadError.story => MessageState(
          icon: Icons.error_outline_rounded,
          title: 'The story could not be loaded',
          text:
              'Try again. If this keeps happening, install the app again from '
              'where you got it.',
          actions: [
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
        LoadError.save => MessageState(
          icon: Icons.error_outline_rounded,
          title: 'Your progress could not be read',
          text:
              'The save may be damaged, or made by a newer version of the app. '
              'Nothing was deleted.',
          actions: [
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
            FilledButton(
              style: quietButtonStyle,
              onPressed: () => _startOver(context),
              child: const Text('Start over'),
            ),
          ],
        ),
      },
    ),
  );
}

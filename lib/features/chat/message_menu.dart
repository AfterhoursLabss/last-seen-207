import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/transcript.dart';

/// The emojis that can be put on a message.
const List<String> reactionEmojis = ['❤️', '😂', '😮', '😢', '🙏', '👍'];

/// What one can do with a message: put an emoji on it, or copy it.
void showMessageMenu(BuildContext context, MessageEntry entry) {
  final services = AppScope.read(context);
  services.sounds.tap();
  unawaited(
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) => _Menu(entry: entry, services: services),
    ),
  );
}

class _Menu extends StatelessWidget {
  const _Menu({required this.entry, required this.services});

  final MessageEntry entry;
  final AppServices services;

  @override
  Widget build(BuildContext context) {
    final chosen = services.director.state.reactions[entry.id];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.x1),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final emoji in reactionEmojis)
                  Semantics(
                    button: true,
                    selected: emoji == chosen,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        services.director.react(entry.id, emoji);
                        Navigator.of(context).pop();
                      },
                      child: Ink(
                        width: Sizes.tapTarget,
                        height: Sizes.tapTarget,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: emoji == chosen ? context.colors.quiet : null,
                        ),
                        child: Center(
                          child: Text(
                            emoji,
                            style: AppText.title,
                            textScaler: TextScaler.noScaling,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (entry.text.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Copy the words'),
                onTap: () {
                  unawaited(Clipboard.setData(ClipboardData(text: entry.text)));
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    );
  }
}

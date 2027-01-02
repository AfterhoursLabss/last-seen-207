import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/shared/brand_mark.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/scroll_area.dart';

/// The words that say who and what is real. Also shown in the credits.
const String fictionNote =
    'The places around Yercaud are real. The school, the trust, the people and '
    'everything they do are invented.';

/// What a new player sees first.
class IntroScreen extends StatelessWidget {
  /// Creates the screen.
  const IntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ContentWidth(
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, space) => ScrollArea(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: space.maxHeight),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: Space.x3),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [SizedBox(), _Welcome(), _FictionNote()],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.x3,
                  Space.x2,
                  Space.x3,
                  Space.x3,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    // The mark above is the one thing in moon here.
                    style: quietButtonStyle,
                    onPressed: AppScope.read(context).player.begin,
                    child: const Text('Start'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.x3),
    child: Column(
      children: [
        const BrandMark(size: Sizes.avatarLarge),
        const SizedBox(height: Space.x3),
        Semantics(
          header: true,
          child: Text(
            'Last Seen 2:07',
            style: AppText.display,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: Space.x2),
        Text(
          'Someone is about to write to you by mistake. Read, reply, and '
          'decide who to trust.',
          style: AppText.body,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Space.x1),
        Text(
          'Messages arrive in real time. You can close the app whenever you '
          'like.',
          style: AppText.body,
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class _FictionNote extends StatelessWidget {
  const _FictionNote();

  @override
  Widget build(BuildContext context) =>
      Text(fictionNote, style: AppText.small, textAlign: TextAlign.center);
}

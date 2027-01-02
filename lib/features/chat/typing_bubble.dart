import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/director.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/tempo.dart';
import 'package:last_seen_207/features/chat/bubble.dart';
import 'package:last_seen_207/shared/avatar.dart';
import 'package:last_seen_207/shared/typing_dots.dart';

/// Somebody is writing, recording or sending.
class TypingBubble extends StatelessWidget {
  /// Creates the bubble.
  const TypingBubble({
    super.key,
    required this.activity,
    required this.isGroup,
  });

  /// Who does what.
  final Activity activity;

  /// Whether several people write in this chat.
  final bool isGroup;

  @override
  Widget build(BuildContext context) {
    final director = AppScope.read(context).director;
    final person = activity.person!;
    final colors = context.colors;
    final icon = switch (activity.doing) {
      Doing.recording => Icons.mic_rounded,
      Doing.sending => Icons.attach_file_rounded,
      _ => null,
    };
    final hasAvatar =
        isGroup && MediaQuery.textScalerOf(context).scale(1) < 1.5;
    return Semantics(
      label: '${director.nameOf(person)} ${describeActivity(activity.doing)}',
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (hasAvatar) ...[
            Avatar.person(context, person, size: Sizes.avatarSmall),
            const SizedBox(width: Space.x1),
          ],
          Expanded(
            child: Bubble(
              isMine: false,
              startsRun: true,
              endsRun: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: Sizes.iconSmall, color: colors.soft),
                    const SizedBox(width: Space.x1),
                  ],
                  SizedBox(
                    height: Space.x3,
                    child: Center(child: TypingDots(color: colors.soft)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "typing…", and so on.
String describeActivity(Doing doing) => switch (doing) {
  Doing.recording => 'recording audio…',
  Doing.sending => 'sending…',
  Doing.typing || Doing.waiting => 'typing…',
};

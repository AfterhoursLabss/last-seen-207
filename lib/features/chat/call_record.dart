import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/transcript.dart';
import 'package:last_seen_207/features/call/call_words_screen.dart';
import 'package:last_seen_207/features/chat/bubble.dart';
import 'package:last_seen_207/shared/dates.dart';

/// A call that is over. It leads to what was said.
class CallRecord extends StatelessWidget {
  /// Creates the record.
  const CallRecord({super.key, required this.entry});

  /// The call.
  final CallEntry entry;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.read(context);
    final colors = context.colors;
    final isMine = entry.isOutgoing;
    final kind = entry.isVideo ? 'video call' : 'voice call';
    final end = entry.end;
    final canOpen = !entry.isMissed && entry.lines.isNotEmpty;
    final ink = isMine ? colors.onMine : colors.text;
    final soft = isMine ? colors.onMineSoft : colors.soft;
    final title = entry.isMissed
        ? 'Missed $kind'
        : '${kind[0].toUpperCase()}${kind.substring(1)}';
    final about = [
      if (end != null) formatLength(end.difference(entry.time)),
      if (canOpen) 'Read what was said',
    ].join('  ·  ');
    final content = Padding(
      padding: const EdgeInsets.all(Space.x1),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: Sizes.avatar,
            height: Sizes.avatar,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ink.withValues(alpha: 0.08),
            ),
            child: Icon(
              entry.isMissed
                  ? Icons.phone_missed_rounded
                  : entry.isVideo
                  ? Icons.videocam_rounded
                  : isMine
                  ? Icons.call_made_rounded
                  : Icons.call_received_rounded,
              color: entry.isMissed ? colors.alert : ink,
              size: Sizes.icon,
            ),
          ),
          const SizedBox(width: Space.x1 + Space.half),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.strong.tint(ink)),
                if (about.isNotEmpty)
                  Text(about, style: AppText.small.tint(soft)),
                MessageTime(time: entry.time, color: soft),
              ],
            ),
          ),
        ],
      ),
    );
    return Bubble(
      isMine: isMine,
      startsRun: true,
      endsRun: true,
      padding: EdgeInsets.zero,
      child: canOpen
          ? Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () =>
                    services.navigator.open(CallWordsScreen(entry: entry)),
                child: Semantics(button: true, child: content),
              ),
            )
          : content,
    );
  }
}

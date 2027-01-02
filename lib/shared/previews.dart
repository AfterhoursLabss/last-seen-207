import 'package:flutter/material.dart';
import 'package:last_seen_207/app/story_player.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_node.dart';

/// One line that says what [entry] is, for the inbox and for the bar that leads
/// to another chat.
String previewOf(ChatEntry entry, Story story, {required bool isGroup}) {
  switch (entry.event.kind) {
    case EventKind.reply:
      return 'You: ${entry.reply}';
    case EventKind.evidence:
      return 'Added to the Evidence Board: '
          '${story.evidence[entry.event.evidenceId]!.title}';
    case EventKind.solved:
      return 'You solved the puzzle';
    case EventKind.skipped:
      return 'You skipped the puzzle';
    case EventKind.line:
      break;
  }
  final node = entry.node;
  final text = switch (node) {
    SystemNode(:final text) => text,
    MessageNode(:final text) => text,
    VoiceNode() => 'Voice note',
    ImageNode(:final caption) => caption == null ? 'Photo' : 'Photo: $caption',
    CallNode(:final isVideo) => isVideo ? 'Video call' : 'Voice call',
    _ => '',
  };
  if (!isGroup || entry.from == null) return text;
  return '${story.characters[entry.from]!.shortName}: $text';
}

/// A moment as the inbox shows it: a time today, "Yesterday", or a date.
String formatMoment(BuildContext context, DateTime moment, DateTime now) {
  final day = DateUtils.dateOnly(moment);
  final today = DateUtils.dateOnly(now);
  final localizations = MaterialLocalizations.of(context);
  if (day == today) return formatTime(context, moment);
  if (day == DateUtils.addDaysToDate(today, -1)) return 'Yesterday';
  return localizations.formatShortMonthDay(moment);
}

/// A time of day, the way the phone is set up to show it.
String formatTime(BuildContext context, DateTime moment) =>
    TimeOfDay.fromDateTime(moment).format(context);

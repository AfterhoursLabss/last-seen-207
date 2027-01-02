import 'package:flutter/material.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/transcript.dart';

/// The last thing that was said in a chat, in one line.
final class Preview {
  /// Creates a preview.
  const Preview(this.text, {this.icon, this.isMine = false, this.sender});

  /// The preview of [log], or null when nobody has said anything.
  static Preview? of(ChatLog log) {
    for (final entry in log.entries.reversed) {
      final preview = ofEntry(entry);
      if (preview != null) return preview;
    }
    return null;
  }

  /// The preview of [entry]. Null for what is not a message: notes, clues,
  /// puzzles.
  static Preview? ofEntry(Entry entry) => switch (entry) {
    MessageEntry(isRetracted: true, :final person) => Preview(
      'This message was deleted',
      icon: Icons.block_rounded,
      isMine: person == null,
    ),
    MessageEntry(:final person, :final text, :final node) => switch (node) {
      VoiceNode() => Preview(
        'Voice message',
        icon: Icons.mic_rounded,
        isMine: person == null,
        sender: person,
      ),
      PhotoNode() => Preview(
        text.isEmpty ? 'Photo' : text,
        icon: Icons.photo_camera_rounded,
        isMine: person == null,
        sender: person,
      ),
      DocNode(:final title) => Preview(
        title,
        icon: Icons.description_rounded,
        isMine: person == null,
        sender: person,
      ),
      PlaceNode(:final title) => Preview(
        title,
        icon: Icons.place_rounded,
        isMine: person == null,
        sender: person,
      ),
      _ => Preview(text, isMine: person == null, sender: person),
    },
    CallEntry(:final isMissed, :final isVideo) => Preview(
      isMissed
          ? (isVideo ? 'Missed video call' : 'Missed voice call')
          : (isVideo ? 'Video call' : 'Voice call'),
      icon: isMissed
          ? Icons.phone_missed_rounded
          : isVideo
          ? Icons.videocam_rounded
          : Icons.call_rounded,
    ),
    NoteEntry() || ClueEntry() || PuzzleEntry() || WindowEntry() => null,
  };

  /// The words.
  final String text;

  /// A picture of what it is, for everything that is not plain text.
  final IconData? icon;

  /// Whether the player sent it.
  final bool isMine;

  /// Who sent it, for groups.
  final String? sender;
}

/// How many messages of [log] came after the first [seen] entries.
int countUnread(ChatLog log, int unseen) {
  if (unseen <= 0) return 0;
  return log.entries
      .skip(log.entries.length - unseen)
      .where(
        (entry) => switch (entry) {
          MessageEntry(:final isMine) => !isMine,
          CallEntry(:final isMissed) => isMissed,
          _ => false,
        },
      )
      .length;
}

import 'package:last_seen_207/engine/story_node.dart';

/// How long a character seems to type before [node] arrives.
///
/// 300 ms plus 30 ms a character, from 600 to 3500 ms. A writer can set the
/// time by hand with `typingMs`.
Duration typingTime(MessageNode node) => Duration(
  milliseconds: node.typingMs ?? (300 + 30 * node.text.length).clamp(600, 3500),
);

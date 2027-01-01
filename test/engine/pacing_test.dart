import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/engine/pacing.dart';
import 'package:last_seen_207/engine/story_node.dart';

int typing(String text, {int? typingMs}) => typingTime(
  MessageNode(
    'm',
    from: 'anu',
    threadId: 'anu',
    text: text,
    typingMs: typingMs,
    next: 'n',
  ),
).inMilliseconds;

void main() {
  test('typing takes 300 ms plus 30 ms a character', () {
    expect(typing('x' * 50), 1800);
  });

  test('typing takes between 600 and 3500 ms', () {
    expect(typing('No.'), 600);
    expect(typing('x' * 500), 3500);
  });

  test('a writer can set the time by hand', () {
    expect(typing('No.', typingMs: 8000), 8000);
    expect(typing('x' * 500, typingMs: 200), 200);
  });
}

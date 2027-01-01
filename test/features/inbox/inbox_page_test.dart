import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_bundle.dart';
import '../../support/harness.dart';
import '../../support/memory_store.dart';
import '../../support/story_files.dart';

void main() {
  final threeChats = FakeBundle.story({
    'start': message('Karthik?', next: 'b'),
    'b': message(
      'Who is this? Why does my sister have your number, of all numbers?',
      from: 'dev',
      thread: 'find_anu',
      next: 'c',
    ),
    'c': message("Don't.", from: 'unknown', thread: 'unknown', next: 'w'),
    'w': {
      'type': 'wait',
      'thread': 'unknown',
      'seconds': 3600,
      'label': 'Nobody is writing',
      'next': 'end',
    },
    'end': end(),
  });

  testEverySize('an empty inbox', (tester) async {
    final app = await TestApp.start(tester);
    await app.begin();
    expect(find.text('No messages yet'), findsOneWidget);
    await app.kill();
  });

  testEverySize('an inbox with unread chats and a wait', (tester) async {
    final app = await TestApp.start(tester, bundle: threeChats);
    await app.begin();
    await app.waitFor(find.text('Unknown Number'));
    await expectAccessible(tester);
    for (final finder in [
      find.text('Unknown Number'),
      find.text('Find Anu'),
      find.textContaining('Dev: Who is this?'),
      find.text('Anu'),
      find.text('Nobody is writing'),
      find.text('Skip'),
    ]) {
      await tester.scrollUntilVisible(finder, 80);
    }
  });

  testWidgets('chats are in order of their last message, with its time', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await TestApp.start(tester, bundle: threeChats);
    await app.begin();
    await app.waitFor(find.text('Nobody is writing'));
    final tops = [
      for (final name in ['Unknown Number', 'Find Anu', 'Anu'])
        tester.getTopLeft(find.text(name)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.text('2:07 AM'), findsNWidgets(3));
  });

  testWidgets('the dot goes away once a chat was read', (tester) async {
    await usePhone(tester);
    final semantics = tester.ensureSemantics();
    final app = await TestApp.start(tester, bundle: threeChats);
    await app.begin();
    await app.waitFor(find.text('Nobody is writing'));
    final unread = find.bySemanticsLabel(RegExp('1 unread message'));
    expect(unread, findsNWidgets(3));
    await app.tap(find.text('Anu'));
    await tester.pageBack();
    await app.settle();
    expect(unread, findsNWidgets(2));

    // And it stays away after the app was closed.
    await app.kill();
    await app.launch();
    await app.settle();
    expect(unread, findsNWidgets(2));
    semantics.dispose();
  });

  testWidgets('older chats show the day instead of the time', (tester) async {
    await usePhone(tester);
    final app = await TestApp.start(tester, bundle: threeChats);
    await app.begin();
    await app.waitFor(find.text('Nobody is writing'));
    await app.kill();
    app.clock.offset = const Duration(days: 1);
    await app.launch();
    await app.settle();
    expect(find.text('Yesterday'), findsNWidgets(3));
    await app.kill();
    app.clock.offset = const Duration(days: 9);
    await app.launch();
    await app.settle();
    expect(find.text('Jan 5'), findsNWidgets(3));
  });

  testEverySize('a full phone', (tester) async {
    final app = await TestApp.start(
      tester,
      bundle: threeChats,
      store: _FullStore(),
    );
    await app.begin();
    await app.waitFor(find.textContaining('could not be saved'));
  });
}

class _FullStore extends MemoryStore {
  @override
  Future<void> write(String key, String value) => throw StateError('disk full');
}

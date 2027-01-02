import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/features/chat/message_list.dart';
import 'package:last_seen_207/features/chat/typing_indicator.dart';

import '../../support/fake_bundle.dart';
import '../../support/harness.dart';
import '../../support/story_files.dart';

Map<String, Object?> choice(
  List<Map<String, Object?>> options, {
  String thread = 'anu',
  String? prompt,
}) => {
  'type': 'choice',
  'thread': thread,
  'prompt': ?prompt,
  'options': options,
};

const _longText =
    'I got in through a gap in the fence, and the main building is not empty. '
    'Somebody has been here, and not nine years ago. Tonight.';

/// Opens the first chat in the inbox.
Future<void> openChat(TestApp app, {String name = 'Anu'}) async {
  await app.waitFor(find.text(name));
  await app.tap(find.text(name));
}

void main() {
  testEverySize('a chat with long lines and every kind of reply', (
    tester,
  ) async {
    final app = await TestApp.start(
      tester,
      bundle: FakeBundle.story({
        'start': {
          'type': 'system',
          'thread': 'anu',
          'text': 'Tuesday, 2:07 a.m.',
          'next': 'm1',
        },
        'm1': message('Hi.', next: 'm2'),
        'm2': message(_longText, next: 'pick'),
        'pick': choice(prompt: 'She is waiting for an answer from you.', [
          {
            'text': 'I will stay here. Tell me exactly what you see.',
            'next': 'end',
          },
          {
            'text': 'How did you get this number, and who gave it to you?',
            'gemCost': 12,
            'next': 'end',
          },
          {
            'text': 'The older voice. You have heard it before.',
            'requires': {'evidence': 'ev_overheard'},
            'lockedHint': 'You never asked Anu what she heard downstairs.',
            'next': 'end',
          },
          {'text': 'Ok', 'next': 'end'},
        ]),
        'end': end(),
      }),
    );
    await app.begin();
    await openChat(app);
    await app.waitFor(find.text('Ok'));
    expect(find.text(_longText), findsOneWidget);
    expect(
      find.text('You never asked Anu what she heard downstairs.'),
      findsOneWidget,
    );
    expect(find.text('12'), findsOneWidget);
  });

  testEverySize('a group chat, and someone typing', (tester) async {
    final app = await TestApp.start(
      tester,
      bundle: FakeBundle.story({
        'start': message(
          'Who is this?',
          from: 'dev',
          thread: 'find_anu',
          next: 'b',
        ),
        'b': message(
          'wait. are you up as well',
          from: 'riya',
          thread: 'find_anu',
          next: 'c',
        ),
        'c': message(_longText, from: 'riya', thread: 'find_anu', next: 'end'),
        'end': end(),
      }),
    );
    await app.begin();
    await openChat(app, name: 'Find Anu');
    await app.waitFor(find.textContaining('are you up'));
    await app.waitFor(find.byType(TypingIndicator));
    expect(find.text('Dev'), findsOneWidget);
    expect(find.text('Riya'), findsOneWidget);
    expect(find.textContaining('Riya is typing'), findsOneWidget);
  });

  testEverySize('a wait', (tester) async {
    final app = await TestApp.start(
      tester,
      bundle: FakeBundle.story({
        'start': message('Brb', next: 'w'),
        'w': {
          'type': 'wait',
          'thread': 'anu',
          'seconds': 7200,
          'label': 'Anu is making her way down the hill road',
          'next': 'end',
        },
        'end': end(),
      }),
    );
    await app.begin();
    await openChat(app);
    await app.waitFor(find.textContaining('hill road'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('1:59:'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
  });

  testWidgets('a reply is delivered, and then read', (tester) async {
    await usePhone(tester);
    final app = await TestApp.start(tester);
    await app.begin();
    await openChat(app);
    final reply = find.text("This isn't Karthik. Who are you?");
    await app.waitFor(reply);
    await tester.tap(reply);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Delivered'), findsOneWidget);
    await app.waitFor(find.byType(TypingIndicator));
    expect(find.text('Read'), findsOneWidget);
    expect(find.text('Delivered'), findsNothing);
    // The reply is a bubble now, and the options are gone.
    expect(reply, findsOneWidget);
    expect(find.text("Yes, it's me. Where are you?"), findsNothing);
  });

  testWidgets('a locked reply cannot be sent', (tester) async {
    await usePhone(tester);
    final app = await TestApp.start(
      tester,
      bundle: FakeBundle.story({
        'start': message('Hm?', next: 'pick'),
        'pick': choice([
          {'text': 'Free', 'next': 'end'},
          {
            'text': 'Secret',
            'next': 'end',
            'requires': {'evidence': 'ev_overheard'},
            'lockedHint': 'You never found it.',
          },
        ]),
        'end': end(),
      }),
    );
    await app.begin();
    await openChat(app);
    await app.waitFor(find.text('Secret'));
    await app.tap(find.text('Secret'));
    expect(find.text('Free'), findsOneWidget);
    expect(app.saved.current!.nodeId, 'pick');
  });

  testWidgets('a wait counts down, and the story goes on by itself', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await TestApp.start(
      tester,
      bundle: FakeBundle.story({
        'start': message('Brb', next: 'w'),
        'w': {'type': 'wait', 'seconds': 60, 'label': 'Away', 'next': 'back'},
        'back': message('Back', next: 'end'),
        'end': end(),
      }),
    );
    await app.begin();
    await openChat(app);
    await app.waitFor(find.text('Away'));
    await tester.pump(const Duration(seconds: 20));
    expect(find.textContaining('0:3'), findsOneWidget);
    await app.waitFor(find.text('Back'));
    expect(find.text('Away'), findsNothing);
    expect(app.saved.gems, 10);
  });

  testWidgets('skipping a wait costs a gem', (tester) async {
    await usePhone(tester);
    final app = await TestApp.start(
      tester,
      bundle: FakeBundle.story({
        'start': message('Brb', next: 'w'),
        'w': {'type': 'wait', 'seconds': 9000, 'label': 'Away', 'next': 'back'},
        'back': message('Back', next: 'end'),
        'end': end(),
      }),
    );
    await app.begin();
    await openChat(app);
    await app.waitFor(find.text('Away'));
    await app.tap(find.text('Skip'));
    await app.waitFor(find.text('Back'));
    expect(app.saved.gems, 9);
  });

  testWidgets('a chat left unread does not hide that another one writes', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await TestApp.start(
      tester,
      bundle: FakeBundle.story({
        'start': message('An old line.', next: 'b'),
        'b': message('Who is this?', from: 'dev', thread: 'dev', next: 'c'),
        'c': choice(thread: 'dev', [
          {'text': 'Nobody.', 'next': 'd'},
          {'text': 'A friend.', 'next': 'd'},
        ]),
        'd': message(
          'Hi, I am Riya.',
          from: 'riya',
          thread: 'find_anu',
          next: 'e',
        ),
        'e': choice(thread: 'find_anu', [
          {'text': 'Hi.', 'next': 'end'},
          {'text': 'Hello.', 'next': 'end'},
        ]),
        'end': end(),
      }),
    );
    await app.begin();
    await app.waitFor(find.text('Who is this?'));
    await app.tap(find.text('Dev'));
    await app.waitFor(find.text('Nobody.'));
    expect(find.text('An old line.'), findsOneWidget);
    await app.tap(find.text('Nobody.'));
    await app.waitFor(find.text('Riya: Hi, I am Riya.'));
    expect(find.text('An old line.'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await app.tap(find.text('Riya: Hi, I am Riya.'));
    expect(find.text('Hello.'), findsOneWidget);

    // The open question is offered next to an older unread chat.
    await tester.pageBack();
    await app.settle();
    await app.tap(find.text('Dev'));
    expect(find.text('An old line.'), findsOneWidget);
    await app.tap(find.text('Waiting for your reply'));
    expect(find.text('Hello.'), findsOneWidget);
  });

  testWidgets('the end waits for newer messages, not for older ones', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await TestApp.start(
      tester,
      bundle: FakeBundle.story({
        'start': message('An old line.', next: 'b'),
        'b': message(
          'The photo is old.',
          from: 'dev',
          thread: 'dev',
          next: 'c',
        ),
        'c': message(
          'Count the names.',
          from: 'unknown',
          thread: 'unknown',
          next: 'end',
        ),
        'end': end(),
      }),
    );
    await app.begin();
    await app.waitFor(find.text('The photo is old.'));
    await app.tap(find.text('Dev'));
    await app.waitFor(find.text('Count the names.'));
    await tester.pump(const Duration(seconds: 5));
    await app.settle();
    expect(find.text('Continue'), findsNothing);

    await tester.pageBack();
    await app.settle();
    expect(find.text('Continue'), findsNothing);

    // Anu's line is still unread, but it is older than this one.
    await app.tap(find.text('Count the names.'));
    expect(find.text('An old line.'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    await tester.pageBack();
    await app.settle();
    expect(find.text('An old line.'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('of two other chats, the one that wrote first comes first', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await TestApp.start(
      tester,
      bundle: FakeBundle.story({
        'start': message('Hello', next: 'b'),
        'b': message('A photo.', from: 'dev', thread: 'dev', next: 'c'),
        'c': message(
          'Show them.',
          from: 'unknown',
          thread: 'unknown',
          next: 'end',
        ),
        'end': end(),
      }),
    );
    await app.begin();
    await openChat(app);
    await tester.pump(const Duration(seconds: 20));
    await app.settle();
    expect(find.text('Show them.'), findsNothing);
    await app.tap(find.text('A photo.'));
    await app.tap(find.text('Show them.'));
    expect(find.text('Unknown Number'), findsOneWidget);
  });

  testWidgets('a message in another chat shows at the top', (tester) async {
    await usePhone(tester);
    final app = await TestApp.start(
      tester,
      bundle: FakeBundle.story({
        'start': message('Hello', next: 'b'),
        'b': message(
          "Don't reply to that.",
          from: 'unknown',
          thread: 'unknown',
          next: 'pick',
        ),
        'pick': choice(thread: 'unknown', [
          {'text': 'Who are you?', 'next': 'end'},
          {'text': 'Why not?', 'next': 'end'},
        ]),
        'end': end(),
      }),
    );
    await app.begin();
    await openChat(app);
    final strip = find.text("Don't reply to that.");
    await app.waitFor(strip);
    expect(find.text('Unknown Number'), findsOneWidget);
    await app.tap(strip);
    await app.waitFor(find.text('Who are you?'));

    // Back leads to the inbox, not to the first chat.
    await tester.binding.handlePopRoute();
    await app.settle();
    expect(find.text('Messages'), findsWidgets);
    expect(find.text('Waiting for you'), findsOneWidget);

    // From the first chat, the bar at the bottom leads to the open question.
    await app.tap(find.text('Anu'));
    expect(find.text('Waiting for your reply'), findsOneWidget);
    await app.tap(find.text('Waiting for your reply'));
    expect(find.text('Who are you?'), findsOneWidget);
  });

  group('scrolling', () {
    final manyLines = {
      'start': message('Line 0', next: 'm1'),
      for (var i = 1; i < 40; i++)
        'm$i': message('Line $i', next: i == 39 ? 'end' : 'm${i + 1}'),
      'end': end(),
    };

    Future<TestApp> openLongChat(WidgetTester tester) async {
      await usePhone(tester, size: const Size(360, 800));
      final app = await TestApp.start(
        tester,
        bundle: FakeBundle.story(manyLines),
      );
      await app.begin();
      await openChat(app);
      await app.waitFor(find.text('Line 25'));
      return app;
    }

    ScrollPosition position(WidgetTester tester) => tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(MessageList),
            matching: find.byType(Scrollable),
          ),
        )
        .position;

    testWidgets('new messages stay in view at the bottom', (tester) async {
      final app = await openLongChat(tester);
      await app.waitFor(find.text('Line 28'));
      expect(position(tester).pixels, 0);
      final bottom = tester.getBottomLeft(find.text('Line 28')).dy;
      expect(bottom, lessThan(800));
      expect(bottom, greaterThan(600));
    });

    testWidgets('new lines slide in without a jump or a bounce', (
      tester,
    ) async {
      await openLongChat(tester);
      double top() => tester.getTopLeft(find.text('Line 25')).dy;
      final tops = [top()];
      while (find.text('Line 27').evaluate().isEmpty) {
        await tester.pump(const Duration(milliseconds: 16));
        tops.add(top());
      }
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        tops.add(top());
      }
      // Two lines of 44 came in, and each was announced by a typing bubble
      // that is 4 taller than the line that replaced it.
      expect(tops.first - tops.last, moreOrLessEquals(88, epsilon: 0.5));
      for (var i = 1; i < tops.length; i++) {
        final moved = tops[i - 1] - tops[i];
        expect(moved, lessThan(16), reason: 'jumped up by $moved');
        expect(moved, greaterThan(-2), reason: 'bounced back by $moved');
      }
    });

    testWidgets('reading older messages is never disturbed', (tester) async {
      final app = await openLongChat(tester);
      await tester.drag(find.byType(MessageList), const Offset(0, 500));
      await tester.pump();
      expect(find.text('Latest'), findsOneWidget);
      final before = tester.getTopLeft(find.text('Line 10')).dy;
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          tester.getTopLeft(find.text('Line 10')).dy,
          moreOrLessEquals(before, epsilon: 0.01),
        );
      }
      await app.waitFor(find.text('New messages'));
      expect(
        tester.getTopLeft(find.text('Line 10')).dy,
        moreOrLessEquals(before, epsilon: 0.01),
      );
      await app.tap(find.text('New messages'));
      expect(position(tester).pixels, 0);
      expect(find.text('New messages'), findsNothing);
    });
  });

  testWidgets('nothing moves when the phone asks for reduced motion', (
    tester,
  ) async {
    await usePhone(tester, reduceMotion: true);
    final app = await TestApp.start(
      tester,
      bundle: FakeBundle.story({
        'start': message('One', next: 'b'),
        'b': message(_longText, next: 'end'),
        'end': end(),
      }),
    );
    await app.begin();
    await openChat(app);
    await app.waitFor(find.byType(TypingIndicator));
    expect(tester.binding.hasScheduledFrame, isFalse);
    while (find.text(_longText).evaluate().isEmpty) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    final first = tester.getTopLeft(find.text(_longText)).dy;
    await app.settle();
    expect(tester.getTopLeft(find.text(_longText)).dy, first);
  });
}

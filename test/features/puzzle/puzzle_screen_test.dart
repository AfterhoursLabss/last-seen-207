import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/features/puzzle/code_input.dart';

import '../../support/fake_bundle.dart';
import '../../support/harness.dart';
import '../../support/story_files.dart';

const _code = {
  'type': 'code',
  'title': 'The side-gate padlock',
  'prompt':
      'Four dials. Scratched into the post beside the lock: "the year we '
      'began".',
  'answers': ['1958'],
  'digits': 4,
  'hints': ['The plaque uses Roman numerals.', 'CM means 900.'],
  'hintCostGems': 1,
  'skipAfterAttempts': 2,
  'evidenceOnSolve': ['ev_overheard'],
};

const _word = {
  'type': 'code',
  'title': 'The password',
  'prompt': 'What does everybody call the lake?',
  'answers': ['Emerald', 'emerald lake'],
  'hints': ['It is a colour.'],
  'hintCostGems': 0,
  'skipAfterAttempts': 3,
};

const _order = {
  'type': 'order',
  'title': 'The night, hour by hour',
  'prompt': 'Put what happened in order.',
  'items': [
    {'id': 'c', 'text': 'Your number was sent to her brother.'},
    {'id': 'a', 'text': 'She sent the last voice note, from the corridor.'},
    {'id': 'b', 'text': 'She stopped answering.'},
  ],
  'correctOrder': ['a', 'b', 'c'],
  'hints': ['The voice note came first.'],
  'hintCostGems': 1,
  'skipAfterAttempts': 2,
};

const _choose = {
  'type': 'choose',
  'title': 'Which dormitory?',
  'prompt': 'Match the photo with the old pages.',
  'options': [
    {'id': 'x', 'text': 'Ground floor, twelve beds, arched windows.'},
    {'id': 'y', 'text': 'Top floor, six beds, one round window.'},
  ],
  'correct': 'y',
  'hints': ['Count the beds.'],
  'hintCostGems': 1,
  'skipAfterAttempts': 2,
};

void main() {
  Future<TestApp> open(
    WidgetTester tester,
    Map<String, Object?> puzzle, {
    int gems = 10,
  }) async {
    final app = await TestApp.start(
      tester,
      gems: gems,
      bundle: FakeBundle.story(
        {
          'start': message('Look at this.', next: 'pz'),
          'pz': {
            'type': 'puzzle',
            'puzzleId': 'p_test',
            'onSolved': 'yes',
            'onSkipped': 'no',
          },
          'yes': message('You did it.', next: 'end'),
          'no': message('Never mind.', next: 'end'),
          'end': end(),
        },
        puzzles: {'p_test': puzzle},
      ),
    );
    await app.begin();
    await app.waitFor(find.text('Anu'));
    await app.tap(find.text('Anu'));
    await app.waitFor(find.text('Work it out'));
    await app.tap(find.text('Work it out'));
    return app;
  }

  final codeField = find.descendant(
    of: find.byType(CodeInput),
    matching: find.byType(TextField),
  );
  final submit = find.widgetWithText(FilledButton, 'Try it');
  bool canSubmit(WidgetTester tester) =>
      tester.widget<FilledButton>(submit).onPressed != null;

  Future<void> type(TestApp app, String text) async {
    await app.tester.ensureVisible(codeField);
    await app.tester.enterText(codeField, text);
    await app.settle();
  }

  testEverySize('the way to a puzzle', (tester) async {
    final app = await open(tester, _code);
    await tester.pageBack();
    await app.settle();
    expect(find.text('Work it out'), findsOneWidget);
    expect(find.text('The side-gate padlock'), findsOneWidget);
  });

  testEverySize('a code puzzle', (tester) async {
    final app = await open(tester, _code);
    expect(find.text('The side-gate padlock'), findsOneWidget);
    await type(app, '1957');
    await expectAccessible(tester);
    await app.tap(submit);
    expect(find.textContaining("That isn't it"), findsOneWidget);
    await app.tap(find.text('Show a hint'));
    expect(find.text('Hint 1 of 2'), findsOneWidget);
  });

  testEverySize('a puzzle with a word', (tester) async {
    final app = await open(tester, _word);
    await type(app, 'emerald');
    expect(canSubmit(tester), isTrue);
  });

  testEverySize('an order puzzle', (tester) async {
    final app = await open(tester, _order);
    expect(find.textContaining('Hold and drag'), findsOneWidget);
    await expectAccessible(tester);
    await tester.ensureVisible(submit);
    await app.settle();
    expect(submit.hitTestable(), findsOneWidget);
  });

  testEverySize('a choose puzzle', (tester) async {
    final app = await open(tester, _choose);
    await app.tap(find.textContaining('Top floor'));
    expect(canSubmit(tester), isTrue);
  });

  testWidgets('the right code goes on, and brings its clue', (tester) async {
    await usePhone(tester);
    final app = await open(tester, _code);
    expect(canSubmit(tester), isFalse);
    await type(app, '195');
    expect(canSubmit(tester), isFalse);
    await type(app, '1958');
    await app.tap(submit);
    expect(find.text('You solved it: The side-gate padlock'), findsOneWidget);
    await app.waitFor(find.text('You did it.'));
    expect(app.saved.evidence, contains('ev_overheard'));
    expect(app.saved.current!.events.map((event) => event.kind), [
      EventKind.line,
      EventKind.solved,
      EventKind.evidence,
      EventKind.line,
    ]);
  });

  testWidgets('a code takes nothing but digits, and not too many', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await open(tester, _code);
    await type(app, '1a9 5-8123');
    final field = tester.widget<TextField>(codeField);
    expect(field.controller!.text, '1958');
    expect(field.keyboardType, TextInputType.number);
  });

  testWidgets('"done" on the keyboard sends the code', (tester) async {
    await usePhone(tester);
    final app = await open(tester, _code);
    await type(app, '1958');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await app.settle();
    expect(find.text('You solved it: The side-gate padlock'), findsOneWidget);
  });

  testWidgets('a wrong code says so, and is typed again', (tester) async {
    await usePhone(tester);
    final app = await open(tester, _code);
    await type(app, '1234');
    await app.tap(submit);
    expect(find.textContaining("That isn't it"), findsOneWidget);
    expect(tester.widget<TextField>(codeField).controller!.text, '');
    expect(app.saved.current!.attempts, 1);
    await type(app, '1');
    expect(find.textContaining("That isn't it"), findsNothing);
  });

  testWidgets('hints come one at a time, and cost what they say', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await open(tester, _code);
    await app.tap(find.text('Show a hint'));
    expect(find.text('The plaque uses Roman numerals.'), findsOneWidget);
    expect(find.text('CM means 900.'), findsNothing);
    expect(app.saved.gems, 9);
    await app.tap(find.text('Show another hint'));
    expect(find.text('CM means 900.'), findsOneWidget);
    expect(app.saved.gems, 8);
    expect(find.textContaining('hint'), findsNothing);

    // Paid hints are still there after the app was closed.
    await app.kill();
    await app.launch();
    await app.settle();
    await app.tap(find.text('Anu'));
    await app.tap(find.text('Work it out'));
    expect(find.text('CM means 900.'), findsOneWidget);
    expect(app.saved.gems, 8);
  });

  testWidgets('a puzzle can be skipped after enough tries, not before', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await open(tester, _code);
    expect(find.text('Skip this puzzle'), findsNothing);
    expect(find.textContaining('After 2 wrong tries'), findsOneWidget);
    await type(app, '1111');
    await app.tap(submit);
    expect(find.textContaining('After 1 more wrong try'), findsOneWidget);
    expect(find.textContaining('or skip it below'), findsNothing);
    await type(app, '2222');
    await app.tap(submit);
    expect(find.textContaining('or skip it below'), findsOneWidget);
    await app.tap(find.text('Skip this puzzle'));
    expect(find.text('You skipped it: The side-gate padlock'), findsOneWidget);
    await app.waitFor(find.text('Never mind.'));
    expect(app.saved.evidence, isEmpty);
  });

  testWidgets('a puzzle can be skipped without any gems', (tester) async {
    await usePhone(tester);
    final app = await open(tester, _choose, gems: 0);
    for (var i = 0; i < 2; i++) {
      await app.tap(find.textContaining('Ground floor'));
      await app.tap(submit);
    }
    await app.tap(find.text('Skip this puzzle'));
    await app.waitFor(find.text('Never mind.'));
    expect(app.saved.gems, 0);
  });

  testWidgets('an order is made with the arrows', (tester) async {
    await usePhone(tester);
    final app = await open(tester, _order);
    await app.tap(submit);
    expect(find.textContaining("That isn't it"), findsOneWidget);
    await app.tap(
      find.byTooltip('Move down: Your number was sent to her brother.'),
    );
    await app.tap(
      find.byTooltip('Move down: Your number was sent to her brother.'),
    );
    await app.tap(submit);
    await app.waitFor(find.text('You did it.'));
  });

  testWidgets('an order is made by dragging', (tester) async {
    await usePhone(tester);
    final app = await open(tester, _order);
    final item = find.text('Your number was sent to her brother.');
    final target = tester.getCenter(find.text('She stopped answering.'));
    final gesture = await tester.startGesture(tester.getCenter(item));
    await tester.pump(const Duration(seconds: 1));
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(
        Offset.lerp(
          tester.getCenter(item),
          target + const Offset(0, 40),
          i / 10,
        )!,
      );
      await tester.pump(const Duration(milliseconds: 30));
    }
    await gesture.up();
    await app.settle();
    await app.tap(submit);
    await app.waitFor(find.text('You did it.'));
  });

  testWidgets('an unfinished order is kept while looking at the chat', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await open(tester, _order);
    final item = find.text('Your number was sent to her brother.');
    await app.tap(
      find.byTooltip('Move down: Your number was sent to her brother.'),
    );
    final before = tester.getTopLeft(item).dy;
    await tester.pageBack();
    await app.settle();
    await app.tap(find.text('Work it out'));
    expect(tester.getTopLeft(item).dy, before);
  });

  testWidgets('a choice is picked, and can be changed', (tester) async {
    await usePhone(tester);
    final app = await open(tester, _choose);
    expect(canSubmit(tester), isFalse);
    await app.tap(find.textContaining('Ground floor'));
    await app.tap(find.textContaining('Top floor'));
    await app.tap(submit);
    await app.waitFor(find.text('You did it.'));
  });

  testWidgets('the keyboard covers neither the code nor the button', (
    tester,
  ) async {
    await usePhone(tester, size: const Size(320, 640));
    final app = await open(tester, _code);
    await tester.tap(codeField);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pump();
    await app.settle();
    await app.settle();
    const keyboardTop = 640 - 260;
    expect(tester.getRect(codeField).bottom, lessThan(keyboardTop));
    expect(tester.getRect(submit).bottom, lessThanOrEqualTo(keyboardTop));
  });
}

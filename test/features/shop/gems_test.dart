import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_bundle.dart';
import '../../support/harness.dart';
import '../../support/story_files.dart';

void main() {
  final premium = FakeBundle.story({
    'start': message('Well?', next: 'c'),
    'c': {
      'type': 'choice',
      'thread': 'anu',
      'options': [
        {'text': 'How did you get this number?', 'gemCost': 3, 'next': 'deep'},
        {'text': 'Fine.', 'next': 'end'},
      ],
    },
    'deep': message('From an old register.', next: 'end'),
    'end': end(),
  });

  final waiting = FakeBundle.story({
    'start': message('Wait.', next: 'w'),
    'w': {
      'type': 'wait',
      'thread': 'anu',
      'seconds': 3600,
      'label': 'Gone',
      'next': 'back',
    },
    'back': message('Back.', next: 'end'),
    'end': end(),
  });

  final puzzle = FakeBundle.story(
    {
      'start': message('It is locked.', next: 'p'),
      'p': {
        'type': 'puzzle',
        'thread': 'anu',
        'puzzleId': 'p_gate',
        'onSolved': 'end',
        'onSkipped': 'end',
      },
      'end': end(),
    },
    puzzles: {
      'p_gate': {
        'type': 'code',
        'title': 'The gate',
        'prompt': 'Four digits.',
        'answers': ['1958'],
        'hints': ['Look at the plaque.'],
        'hintCostGems': 2,
        'skipAfterAttempts': 3,
      },
    },
  );

  Future<TestApp> openChat(
    WidgetTester tester,
    FakeBundle bundle,
    String lastText, {
    int gems = 10,
  }) async {
    final app = await TestApp.start(tester, bundle: bundle, gems: gems);
    await app.begin();
    await app.waitFor(find.text('Anu'));
    await app.tap(find.text('Anu'));
    await app.waitFor(find.text(lastText));
    await app.settle();
    return app;
  }

  testEverySize('the gem screen', (tester) async {
    final app = await TestApp.start(tester);
    await app.begin();
    await app.tap(find.bySemanticsLabel('You have 10 gems'));
    await expectAccessible(tester);
    await app.tap(find.text('Add 10 gems for testing'));
    expect(find.text('20'), findsOneWidget);
    expect(app.saved.gems, 20);
  });

  testEverySize('asking before gems are spent', (tester) async {
    final app = await openChat(tester, premium, 'Fine.');
    await app.tap(find.text('How did you get this number?'));
    expect(find.text('Use 3 gems?'), findsOneWidget);
    expect(find.textContaining('and 7 after this'), findsOneWidget);
  });

  testEverySize('not enough gems for a reply', (tester) async {
    final app = await openChat(tester, premium, 'Fine.', gems: 1);
    await app.tap(find.text('How did you get this number?'));
    expect(find.text('Not enough gems'), findsOneWidget);
    expect(
      find.textContaining('This costs 3 gems, and you have 1 gem.'),
      findsOneWidget,
    );
  });

  testWidgets('a premium reply is only sent after yes', (tester) async {
    await usePhone(tester);
    final app = await openChat(tester, premium, 'Fine.');
    await app.tap(find.text('How did you get this number?'));
    await app.tap(find.text('Cancel'));
    expect(app.saved.gems, 10);
    expect(find.text('Fine.'), findsOneWidget);

    await app.tap(find.text('How did you get this number?'));
    await app.tap(find.text('Use 3 gems'));
    expect(app.saved.gems, 7);
    await app.waitFor(find.text('From an old register.'));
  });

  testWidgets('a free reply is sent at once', (tester) async {
    await usePhone(tester);
    final app = await openChat(tester, premium, 'Fine.', gems: 0);
    await app.tap(find.text('Fine.'));
    expect(find.byType(BottomSheet), findsNothing);
    await app.waitFor(find.text('Continue'));
    expect(app.saved.gems, 0);
  });

  testWidgets('with no gems, gems can be added and the reply sent', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await openChat(tester, premium, 'Fine.', gems: 0);
    await app.tap(find.text('How did you get this number?'));
    await app.tap(find.text('Not now'));
    expect(app.saved.gems, 0);
    await app.tap(find.text('How did you get this number?'));
    await app.tap(find.text('Get gems'));
    await app.tap(find.text('Add 10 gems for testing'));
    await tester.pageBack();
    await app.settle();
    await app.tap(find.text('How did you get this number?'));
    await app.tap(find.text('Use 3 gems'));
    expect(app.saved.gems, 7);
  });

  testWidgets('a wait cannot be skipped without gems', (tester) async {
    await usePhone(tester);
    final app = await openChat(tester, waiting, 'Gone', gems: 0);
    await app.tap(find.text('Skip'));
    expect(find.text('Not enough gems'), findsOneWidget);
    expect(find.textContaining('You can also wait.'), findsOneWidget);
    await app.tap(find.text('Not now'));
    expect(find.text('Gone'), findsOneWidget);
    expect(app.saved.gems, 0);
  });

  testWidgets('a wait that ends under the sheet does no harm', (tester) async {
    await usePhone(tester);
    final app = await openChat(tester, waiting, 'Gone', gems: 0);
    await app.tap(find.text('Skip'));
    await tester.pump(const Duration(hours: 1));
    await tester.pump(const Duration(seconds: 5));
    await app.tap(find.text('Get gems'));
    expect(find.text('Add 10 gems for testing'), findsOneWidget);
    await tester.pageBack();
    await app.settle();
    expect(find.text('Back.'), findsOneWidget);
  });

  testWidgets('a hint needs gems, and the puzzle stays as it was', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await openChat(tester, puzzle, 'Work it out', gems: 1);
    await app.tap(find.text('Work it out'));
    await tester.enterText(find.byType(TextField), '19');
    await app.tap(find.text('Show a hint'));
    expect(find.text('Not enough gems'), findsOneWidget);
    await app.tap(find.text('Get gems'));
    await app.tap(find.text('Add 10 gems for testing'));
    await tester.pageBack();
    await app.settle();
    expect(find.text('19'), findsOneWidget);
    await app.tap(find.text('Show a hint'));
    expect(find.text('Look at the plaque.'), findsOneWidget);
    expect(app.saved.gems, 9);
  });
}

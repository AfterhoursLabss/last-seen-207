import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_bundle.dart';
import '../../support/harness.dart';
import '../../support/story_files.dart';

void main() {
  Map<String, Object?> clue(String id, {required String next}) => {
    'type': 'evidence',
    'evidenceId': id,
    'next': next,
  };

  final twoClues = FakeBundle.story({
    'start': message('Karthik gave me his number.', next: 'one'),
    'one': clue('ev_number_source', next: 'b'),
    'b': message("She's fine. Stop texting.", next: 'two'),
    'two': clue('ev_cold_message', next: 'end'),
    'end': end(),
  });

  /// Plays [twoClues] to its end, in the inbox.
  Future<TestApp> findBoth(WidgetTester tester) async {
    final app = await TestApp.start(tester, bundle: twoClues);
    await app.begin();
    await app.waitFor(find.textContaining('Stop texting'));
    await tester.pump(const Duration(seconds: 5));
    await app.settle();
    return app;
  }

  Finder newClues() => find.bySemanticsLabel(RegExp('new clue'));

  testEverySize('an empty board', (tester) async {
    final app = await TestApp.start(tester);
    await app.begin();
    expect(newClues(), findsNothing);
    await app.tap(find.text('Evidence'));
    expect(find.text('No clues yet'), findsOneWidget);
  });

  testEverySize('the board with clues', (tester) async {
    final app = await findBoth(tester);
    await app.tap(find.text('Evidence'));
    expect(find.text("A message from Anu's number"), findsOneWidget);
    await expectAccessible(tester);
  });

  testEverySize('a clue', (tester) async {
    final app = await findBoth(tester);
    await app.tap(find.text('Evidence'));
    await app.tap(find.text("A message from Anu's number"));
    expect(find.textContaining('third person'), findsOneWidget);
    await expectAccessible(tester);
    await tester.ensureVisible(find.text('Open the chat'));
    await app.settle();
    await expectAccessible(tester);
  });

  testWidgets('the newest clue is first, and new ones are marked once', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await findBoth(tester);
    expect(find.bySemanticsLabel(RegExp('2 new clues')), findsOneWidget);
    await app.tap(find.text('Evidence'));
    expect(
      tester.getTopLeft(find.text("A message from Anu's number")).dy,
      lessThan(tester.getTopLeft(find.text('The number that never lapsed')).dy),
    );
    expect(find.text('New · Episode 1'), findsNWidgets(2));

    await app.tap(find.text('Messages'));
    expect(newClues(), findsNothing);
    await app.tap(find.text('Evidence'));
    expect(find.text('Episode 1'), findsNWidgets(2));

    // Also after a restart.
    await app.kill();
    await app.launch();
    await app.settle();
    expect(newClues(), findsNothing);
  });

  testWidgets('back leads from a clue to the board to the inbox', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await findBoth(tester);
    await app.tap(find.text('Evidence'));
    await app.tap(find.text('The number that never lapsed'));
    expect(find.textContaining('nine years'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await app.settle();
    expect(find.text("A message from Anu's number"), findsOneWidget);
    await tester.binding.handlePopRoute();
    await app.settle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text("She's fine. Stop texting."), findsOneWidget);
  });

  testWidgets('a clue leads to the chat it came from', (tester) async {
    await usePhone(tester);
    final app = await findBoth(tester);
    await app.tap(find.text('Evidence'));
    await app.tap(find.text('The number that never lapsed'));
    await app.tap(find.text('Open the chat'));
    expect(find.text('Karthik gave me his number.'), findsOneWidget);
    await tester.pageBack();
    await app.settle();
    expect(find.text('Messages'), findsWidgets);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('a clue in a chat opens, and leads back to the same chat', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await findBoth(tester);
    await app.tap(find.text('Anu'));
    await app.tap(
      find.text('Added to the Evidence Board: The number that never lapsed'),
    );
    expect(find.textContaining('kept the SIM alive'), findsOneWidget);
    await app.tap(find.text('Open the chat'));
    expect(find.text('Karthik gave me his number.'), findsOneWidget);
    // There is only one copy of the chat.
    await tester.pageBack();
    await app.settle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}

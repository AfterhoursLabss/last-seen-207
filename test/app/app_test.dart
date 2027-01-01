import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

import '../support/fake_bundle.dart';
import '../support/harness.dart';
import '../support/memory_store.dart';

void main() {
  testEverySize('the intro', (tester) async {
    await TestApp.start(tester);
    expect(find.text('Last Seen 2:07'), findsOneWidget);
    expect(find.textContaining('are invented'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('the app is dark', (tester) async {
    await TestApp.start(tester);
    final theme = Theme.of(tester.element(find.byType(Scaffold)));
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, AppColors.ink);
  });

  testWidgets('the intro shows once', (tester) async {
    final app = await TestApp.start(tester);
    await app.begin();
    expect(find.text('Start'), findsNothing);
    expect(find.text('No messages yet'), findsOneWidget);
    await app.kill();
    await app.launch();
    expect(find.text('Start'), findsNothing);
    expect(find.text('Messages'), findsWidgets);
  });

  testEverySize('a story that cannot be loaded', (tester) async {
    await TestApp.start(
      tester,
      bundle: FakeBundle.realStory(
        changes: {'story/episodes/episode_01.json': '{'},
      ),
    );
    expect(find.text('The story could not be loaded'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testEverySize('a damaged save', (tester) async {
    await TestApp.start(tester, store: MemoryStore()..values['save'] = '{"a"');
    expect(find.text('Your progress could not be read'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Start over'), findsOneWidget);
  });

  testWidgets('a damaged save is only deleted when the player says so', (
    tester,
  ) async {
    await usePhone(tester);
    final store = MemoryStore()..values['save'] = '{"a"';
    final app = await TestApp.start(tester, store: store);

    await app.tap(find.text('Try again'));
    expect(find.text('Your progress could not be read'), findsOneWidget);
    expect(store.values['save'], '{"a"');

    await app.tap(find.text('Start over'));
    await app.tap(find.text('Cancel'));
    expect(store.values['save'], '{"a"');

    await app.tap(find.text('Start over'));
    await app.tap(find.text('Delete and start over'));
    await tester.pump();
    expect(store.values['save'], isNull);
    expect(find.text('Last Seen 2:07'), findsOneWidget);
  });
}

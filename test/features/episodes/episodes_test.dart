import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_bundle.dart';
import '../../support/harness.dart';
import '../../support/story_files.dart';

/// Two episodes of one message each.
FakeBundle twoEpisodes() => FakeBundle.realStory(
  changes: {
    for (final (number, title) in [(1, 'First'), (2, 'Second')])
      'story/episodes/episode_0$number.json': jsonEncode({
        'id': 'episode_0$number',
        'number': number,
        'title': title,
        'summary': 'What happens in the episode, in a line or two of text.',
        'start': 'start',
        'nodes': {
          'start': message('$title message', next: 'end'),
          'end': {
            'type': 'end',
            'cliffhanger':
                "Someone else is holding Anu's phone. And someone else knows "
                'you are awake.',
            'nextEpisode': 'episode_0${number + 1}',
          },
        },
      }),
  },
);

void main() {
  Future<TestApp> playFirst(WidgetTester tester) async {
    final app = await TestApp.start(tester, bundle: twoEpisodes());
    await app.begin();
    await app.waitFor(find.text('First message'));
    await app.tap(find.text('First message'));
    await app.waitFor(find.text('Continue'));
    return app;
  }

  testEverySize('the episode list, before and after the first ends', (
    tester,
  ) async {
    final app = await TestApp.start(tester, bundle: twoEpisodes());
    await app.begin();
    await app.tap(find.text('Episodes'));
    expect(find.text('Playing now'), findsOneWidget);
    await tester.ensureVisible(find.text('Continue'));
    await tester.pump();
    await expectAccessible(tester);
    await app.waitFor(find.text('Finished'));
    await tester.scrollUntilVisible(find.text('Start Episode 2'), 100);
    expect(find.text('Ready to start'), findsOneWidget);
  });

  testEverySize('the end of an episode', (tester) async {
    final app = await playFirst(tester);
    await app.tap(find.text('Continue'));
    expect(find.text('End of Episode 1'), findsOneWidget);
    expect(find.textContaining('knows you are awake'), findsOneWidget);
    expect(find.text('Start Episode 2'), findsOneWidget);
  });

  testWidgets('the next episode starts from the end of the last one', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await playFirst(tester);
    await app.tap(find.text('Continue'));
    await app.tap(find.text('Start Episode 2'));
    await app.waitFor(find.text('Second message'));
    expect(app.saved.episodes, hasLength(2));

    // Both episodes are in the same chat, under their own headings.
    await app.tap(find.text('Second message'));
    expect(find.text('First'), findsOneWidget);
    expect(find.text('Second'), findsOneWidget);

    // The third episode is not written, and the app says so.
    await app.waitFor(find.text('Continue'));
    await app.tap(find.text('Continue'));
    expect(find.textContaining('still being written'), findsOneWidget);
    expect(find.textContaining('Start Episode'), findsNothing);
    await app.tap(find.text('Back to messages'));
    expect(find.text('Messages'), findsWidgets);
  });

  testWidgets('a locked episode says what opens it', (tester) async {
    await usePhone(tester);
    final app = await TestApp.start(tester, bundle: twoEpisodes());
    await app.begin();
    await app.tap(find.text('Episodes'));
    expect(find.text('Opens when Episode 1 is finished'), findsOneWidget);
    expect(find.text('Start Episode 2'), findsNothing);
  });

  testWidgets('a finished episode shows its ending again', (tester) async {
    await usePhone(tester);
    final app = await playFirst(tester);
    await tester.pageBack();
    await app.settle();
    await app.tap(find.text('Episodes'));
    await app.tap(find.text('See how it ended'));
    expect(find.text('End of Episode 1'), findsOneWidget);
  });

  testWidgets('back goes to the inbox, and then out of the app', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await playFirst(tester);
    await tester.pageBack();
    await app.settle();
    await app.tap(find.text('Episodes'));
    expect(find.text('Ready to start'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await app.settle();
    expect(find.text('Ready to start'), findsNothing);
    final scope = tester.widget<PopScope<Object?>>(
      find.byWidgetPredicate((widget) => widget is PopScope),
    );
    expect(scope.canPop, isTrue);
  });
}

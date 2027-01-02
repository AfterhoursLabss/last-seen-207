import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/data/notification_service.dart';

import '../support/fake_bundle.dart';
import '../support/fake_notifications.dart';
import '../support/harness.dart';
import '../support/story_files.dart';

/// A chat that waits for [seconds], and then goes on.
FakeBundle waitStory({
  int seconds = 3600,
  String? notification = 'Anu wrote.',
}) => FakeBundle.story({
  'start': message('Wait.', next: 'w'),
  'w': {
    'type': 'wait',
    'thread': 'anu',
    'seconds': seconds,
    'label': 'Gone',
    'notification': ?notification,
    'next': 'back',
  },
  'back': message('Back.', next: 'end'),
  'end': end(),
});

void main() {
  // The clock in these tests starts on January 5 at 2:07 at night.
  Future<TestApp> startWaiting(
    WidgetTester tester, {
    FakeNotifications? notifications,
    FakeBundle? bundle,
    Duration later = Duration.zero,
  }) async {
    await usePhone(tester);
    final app = await TestApp.start(
      tester,
      bundle: bundle ?? waitStory(),
      notifications: notifications ?? FakeNotifications(isOn: true),
    );
    app.clock.offset = later;
    await app.begin();
    await app.waitFor(find.text('Gone'));
    return app;
  }

  testWidgets('a wait plans a notification with the text of the story', (
    tester,
  ) async {
    final app = await startWaiting(tester, later: const Duration(hours: 9));
    expect(
      app.notifications.planned,
      PlannedNotification(
        threadId: 'anu',
        title: 'Anu',
        text: 'Anu wrote.',
        at: app.saved.current!.resumeAt!,
      ),
    );
  });

  testWidgets('at night it waits until the quiet hours are over', (
    tester,
  ) async {
    final app = await startWaiting(tester);
    expect(app.saved.current!.resumeAt!.hour, 3);
    expect(app.notifications.planned!.at, DateTime(2027, 1, 5, 8));
  });

  testWidgets('it is taken back when the wait is skipped', (tester) async {
    final app = await startWaiting(tester);
    await app.tap(find.text('Skip'));
    expect(app.notifications.planned, isNull);
  });

  testWidgets('it is taken back when the wait ends', (tester) async {
    final app = await startWaiting(tester, bundle: waitStory(seconds: 30));
    expect(app.notifications.planned, isNotNull);
    await app.waitFor(find.textContaining('Back.'));
    expect(app.notifications.planned, isNull);
  });

  testWidgets('it stays planned after the app is closed', (tester) async {
    final app = await startWaiting(tester);
    final planned = app.notifications.planned;
    await app.kill();
    expect(app.notifications.planned, planned);
    await app.launch();
    await app.settle();
    expect(app.notifications.planned, planned);
  });

  testWidgets('a notification from an old wait is taken back at the start', (
    tester,
  ) async {
    final app = await startWaiting(tester);
    await app.kill();
    app.clock.offset = const Duration(hours: 2);
    await app.launch();
    await app.waitFor(find.textContaining('Back.'));
    expect(app.notifications.planned, isNull);
  });

  testWidgets('starting over takes it back', (tester) async {
    final app = await startWaiting(tester);
    await app.tap(find.text('Settings'));
    await app.tap(find.text('Start over'));
    await app.tap(find.text('Delete my progress'));
    expect(app.notifications.planned, isNull);
  });

  testWidgets('nothing is planned without permission', (tester) async {
    final app = await startWaiting(tester, notifications: FakeNotifications());
    expect(app.notifications.planned, isNull);
    expect(app.notifications.timesAsked, 0);

    // The player allows it in the phone's settings, and comes back.
    await app.leave();
    app.notifications.isOn = true;
    await app.comeBack();
    expect(app.notifications.planned, isNotNull);
  });

  testWidgets('a wait without a text plans nothing', (tester) async {
    final app = await startWaiting(
      tester,
      bundle: waitStory(notification: null),
    );
    expect(app.notifications.planned, isNull);
  });

  testWidgets('tapping a notification opens its chat', (tester) async {
    final app = await startWaiting(tester);
    await app.tap(find.text('Episodes'));
    app.notifications.tap('anu');
    await app.settle();
    expect(find.text('Wait.'), findsOneWidget);
    await tester.pageBack();
    await app.settle();
    expect(find.text('Messages'), findsWidgets);
  });

  testWidgets('a notification for the chat that is open changes nothing', (
    tester,
  ) async {
    final app = await startWaiting(tester, bundle: waitStory(seconds: 30));
    await app.tap(find.text('Anu'));
    app.notifications.tap('anu');
    await app.settle();
    await app.waitFor(find.text('Back.'));
    await app.waitFor(find.text('Continue'));
    await tester.pageBack();
    await app.settle();
    expect(find.text('Wait.'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('unread')), findsNothing);
  });

  testWidgets('a notification can start the app in its chat', (tester) async {
    final app = await startWaiting(tester);
    await app.kill();
    app.notifications.launchThread = 'anu';
    await app.launch();
    await app.settle();
    expect(find.text('Wait.'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
  });

  testWidgets('an old notification does nothing after starting over', (
    tester,
  ) async {
    await usePhone(tester);
    await TestApp.start(
      tester,
      notifications: FakeNotifications(isOn: true)..launchThread = 'anu',
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('the story plays on a phone without notifications', (
    tester,
  ) async {
    final app = await startWaiting(
      tester,
      bundle: waitStory(seconds: 30),
      notifications: FakeNotifications()..isBroken = true,
    );
    await app.waitFor(find.textContaining('Back.'));
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_bundle.dart';
import '../../support/fake_notifications.dart';
import '../../support/harness.dart';
import '../../support/story_files.dart';

void main() {
  final story = FakeBundle.story({
    'start': message('Hi', next: 'b'),
    'b': message("Don't.", from: 'unknown', thread: 'unknown', next: 'w'),
    'w': {
      'type': 'wait',
      'thread': 'anu',
      'seconds': 7200,
      'label': 'Gone',
      'notification': 'Anu wrote.',
      'next': 'back',
    },
    'back': message('Back.', next: 'end'),
    'end': end(),
  });

  Future<TestApp> openSettings(
    WidgetTester tester, {
    FakeNotifications? notifications,
  }) async {
    final app = await TestApp.start(
      tester,
      bundle: story,
      notifications: notifications ?? FakeNotifications(isOn: true),
    );
    await app.begin();
    await app.waitFor(find.text('Gone'));
    await app.tap(find.text('Settings'));
    return app;
  }

  bool isOn(WidgetTester tester, String label) => tester
      .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, label))
      .value;

  testEverySize('the settings', (tester) async {
    await openSettings(tester);
    await expectAccessible(tester);
    for (final text in ['Quiet hours', 'Unknown Number', 'Start over']) {
      await tester.scrollUntilVisible(
        find.text(text),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await expectAccessible(tester);
    }
  });

  testEverySize('the settings of someone who has met nobody', (tester) async {
    final app = await TestApp.start(tester);
    await app.begin();
    await app.tap(find.text('Settings'));
    await app.tap(find.textContaining('Once people have written'));
    expect(find.text('Anu Sekar'), findsNothing);
  });

  testEverySize('picking an hour', (tester) async {
    final app = await openSettings(tester);
    await app.tap(find.text('From'));
    expect(find.text('Quiet from'), findsOneWidget);
    expect(find.text('10:00 PM').hitTestable(), findsWidgets);
  });

  testEverySize('asking before starting over', (tester) async {
    final app = await openSettings(tester);
    await app.tap(find.text('Start over'));
    expect(find.text('Start over?'), findsOneWidget);
  });

  testEverySize('the credits', (tester) async {
    final app = await openSettings(tester);
    await app.tap(find.text('Credits and licences'));
    await expectAccessible(tester);
    await app.tap(find.text('Tenor Sans'));
    expect(find.textContaining('SIL OPEN FONT LICENSE'), findsOneWidget);
  });

  testEverySize('notifications that the phone blocks', (tester) async {
    final app = await openSettings(
      tester,
      notifications: FakeNotifications(willSayYes: false),
    );
    expect(isOn(tester, 'When someone writes'), isFalse);
    await app.tap(find.text('When someone writes'));
    expect(isOn(tester, 'When someone writes'), isFalse);
    expect(
      find.text('Your phone does not let this app show notifications.'),
      findsOneWidget,
    );
    await app.tap(find.text('Open the phone settings'));
    expect(app.notifications.timesOpenedSettings, 1);
  });

  testWidgets('notifications go off and on', (tester) async {
    await usePhone(tester);
    final app = await openSettings(tester);
    expect(app.notifications.planned, isNotNull);
    await app.tap(find.text('When someone writes'));
    expect(isOn(tester, 'When someone writes'), isFalse);
    expect(app.notifications.planned, isNull);

    // Also after a restart.
    await app.kill();
    await app.launch();
    await app.settle();
    expect(app.notifications.planned, isNull);
    await app.tap(find.text('Settings'));
    await app.tap(find.text('When someone writes'));
    expect(app.notifications.planned, isNotNull);
    expect(app.notifications.timesAsked, 0);
  });

  testWidgets('quiet hours move the notification', (tester) async {
    await usePhone(tester);
    final app = await openSettings(tester);
    DateTime at() => app.notifications.planned!.at;
    // The wait ends just after four at night.
    expect(at(), DateTime(2027, 1, 5, 8));
    await app.tap(find.text('Until'));
    await app.tap(find.text('6:00 AM'));
    expect(at(), DateTime(2027, 1, 5, 6));
    await app.tap(find.text('From'));
    // The hour they end cannot also be the hour they begin.
    expect(find.text('6:00 AM'), findsOneWidget);
    await app.tap(find.text('5:00 AM'));
    expect(at().hour, 4);
    await app.tap(find.text('From'));
    await app.tap(find.text('10:00 PM').last);
    expect(at(), DateTime(2027, 1, 5, 6));
    await app.tap(find.text('Quiet hours'));
    expect(at().hour, 4);
    expect(find.text('From'), findsNothing);
  });

  testWidgets('night mode lets one person through', (tester) async {
    await usePhone(tester);
    final app = await openSettings(tester);
    expect(isOn(tester, 'Anu Sekar'), isFalse);
    expect(isOn(tester, 'Unknown Number'), isFalse);
    expect(find.text('Dev Sekar'), findsNothing);
    await app.tap(find.text('Unknown Number'));
    expect(app.notifications.planned!.at.hour, 8);
    await app.tap(find.text('Anu Sekar'));
    expect(app.notifications.planned!.at.hour, 4);
    await app.tap(find.text('Anu Sekar'));
    expect(app.notifications.planned!.at.hour, 8);
  });

  testWidgets('starting over asks first', (tester) async {
    await usePhone(tester);
    final app = await openSettings(tester);
    await app.tap(find.text('Start over'));
    await app.tap(find.text('Cancel'));
    expect(app.store.values, contains('save'));
    expect(find.text('Settings'), findsWidgets);
    await app.tap(find.text('Start over'));
    await app.tap(find.text('Delete my progress'));
    expect(app.store.values, isNot(contains('save')));
    expect(find.text('Start'), findsOneWidget);

    // A new game begins with nothing, in the inbox.
    await app.begin();
    await app.settle();
    expect(find.text('No messages yet'), findsOneWidget);
    await app.waitFor(find.text('Anu'));
    expect(app.saved.gems, 10);
  });

  testWidgets('the licences of the software', (tester) async {
    await usePhone(tester);
    final app = await openSettings(tester);
    await app.tap(find.text('Credits and licences'));
    await app.tap(find.text('Open source software'));
    expect(find.text('AfterHours Labs'), findsWidgets);
    await tester.pageBack();
    await app.settle();
    expect(find.text('Credits'), findsOneWidget);
  });

  group('the offer after the first cliffhanger', () {
    final short = FakeBundle.story({
      'start': message('Hi', next: 'end'),
      'end': end(),
    });

    Future<TestApp> finish(
      WidgetTester tester, {
      FakeNotifications? notifications,
    }) async {
      final app = await TestApp.start(
        tester,
        bundle: short,
        notifications: notifications,
      );
      await app.begin();
      await app.waitFor(find.text('Anu'));
      expect(app.notifications.timesAsked, 0);
      await app.tap(find.text('Anu'));
      await app.waitFor(find.text('Continue'));
      await app.tap(find.text('Continue'));
      return app;
    }

    testEverySize('offering notifications', (tester) async {
      final app = await finish(tester);
      await app.tap(find.text('Turn on notifications'));
      expect(app.notifications.timesAsked, 1);
      expect(find.textContaining('Notifications are on'), findsOneWidget);
    });

    testWidgets('saying no is respected', (tester) async {
      await usePhone(tester);
      final app = await finish(tester);
      await app.tap(find.text('No thanks'));
      expect(find.text('Turn on notifications'), findsNothing);
      await app.kill();
      await app.launch();
      await app.settle();
      await app.tap(find.text('Episodes'));
      await app.tap(find.text('See how it ended'));
      expect(find.text('Turn on notifications'), findsNothing);
      expect(app.notifications.timesAsked, 0);
    });

    testWidgets('a phone that says no', (tester) async {
      await usePhone(tester);
      final app = await finish(
        tester,
        notifications: FakeNotifications(willSayYes: false),
      );
      await app.tap(find.text('Turn on notifications'));
      expect(find.textContaining('Notifications are off'), findsOneWidget);
    });

    testWidgets('quiet nights are only promised while they are on', (
      tester,
    ) async {
      await usePhone(tester);
      final app = await finish(tester);
      expect(find.textContaining('Nights stay quiet.'), findsOneWidget);
      await app.tap(find.text('Back to messages'));
      await app.tap(find.text('Settings'));
      await app.tap(find.text('Quiet hours'));
      await app.tap(find.text('Episodes'));
      await app.tap(find.text('See how it ended'));
      expect(find.text('Turn on notifications'), findsOneWidget);
      expect(find.textContaining('Nights stay quiet.'), findsNothing);
      await app.tap(find.text('Turn on notifications'));
      expect(find.text('Notifications are on.'), findsOneWidget);
    });

    testWidgets('nothing is offered when the phone already allows it', (
      tester,
    ) async {
      await usePhone(tester);
      await finish(tester, notifications: FakeNotifications(isOn: true));
      expect(find.text('Turn on notifications'), findsNothing);
    });
  });
}

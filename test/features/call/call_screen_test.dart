import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_bundle.dart';
import '../../support/harness.dart';
import '../../support/story_files.dart';

const _lines = [
  'Who is this?',
  'Why is your number the last thing my sister ever sent me?',
  "Don't hang up. Please. Don't hang up on me.",
];

const _asset = 'assets/audio/call_001.m4a';

FakeBundle callStory({bool hasFile = false}) {
  final bundle = FakeBundle.story({
    'start': message('Calling you.', next: 'call'),
    'call': {
      'type': 'call',
      'from': 'dev',
      'thread': 'anu',
      'clip': 'call_001',
      'kind': 'voice',
      'durationSec': 20,
      'lines': _lines,
      'next': 'after',
    },
    'after': message('So now you know.', next: 'end'),
    'end': end(),
  });
  if (hasFile) bundle.files[_asset] = Uint8List(1);
  return bundle;
}

void main() {
  Future<TestApp> ring(WidgetTester tester, {bool hasFile = false}) async {
    final app = await TestApp.start(
      tester,
      bundle: callStory(hasFile: hasFile),
    );
    await app.begin();
    await app.waitFor(find.text('Incoming voice call'));
    return app;
  }

  testEverySize('a ringing call', (tester) async {
    await ring(tester);
    expect(find.text('Dev Sekar'), findsOneWidget);
    expect(find.text('Answer'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
  });

  testEverySize('a call, and its end', (tester) async {
    final app = await ring(tester);
    await app.tap(find.text('Answer'));
    await app.waitFor(find.text(_lines[1]));
    await expectAccessible(tester);
    await app.waitFor(find.text('Call ended'));
    for (final line in _lines) {
      expect(find.text(line), findsOneWidget);
    }
  });

  testEverySize('a missed call', (tester) async {
    final app = await ring(tester);
    await app.tap(find.text('Not now'));
    await tester.scrollUntilVisible(find.text('Call back'), 80);
    expect(find.text('You missed a call from Dev.'), findsOneWidget);
  });

  testWidgets('nothing pulses when the phone asks for reduced motion', (
    tester,
  ) async {
    await usePhone(tester, reduceMotion: true);
    final app = await ring(tester);
    expect(tester.binding.hasScheduledFrame, isFalse);
    // The captions still keep time.
    await app.tap(find.text('Answer'));
    await app.waitFor(find.text(_lines[1]));
    expect(find.text('End call'), findsOneWidget);
  });

  testWidgets('captions come one by one, and then the story goes on', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await ring(tester);
    await app.tap(find.text('Answer'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text(_lines[0]), findsOneWidget);
    expect(find.text(_lines[1]), findsNothing);
    await app.waitFor(find.text(_lines[1]));
    expect(find.text(_lines[2]), findsNothing);
    await app.waitFor(find.text('Call ended'));
    await app.tap(find.text('Back to the chat'));

    // The call is written down in the chat, with every word of it.
    expect(find.text('Voice call, 0:20'), findsOneWidget);
    expect(find.text(_lines[2]), findsNothing);
    await app.tap(find.text('Read what was said'));
    expect(find.text(_lines[2]), findsOneWidget);
    await app.tap(find.text('Hide what was said'));
    expect(find.text(_lines[2]), findsNothing);
    await app.waitFor(find.text('So now you know.'));
  });

  testWidgets('ending a call early still shows what was said', (tester) async {
    await usePhone(tester);
    final app = await ring(tester);
    await app.tap(find.text('Answer'));
    await app.tap(find.text('End call'));
    expect(find.text('Call ended'), findsOneWidget);
    expect(find.text(_lines[2]), findsOneWidget);
  });

  testWidgets('a missed call waits, and can be returned', (tester) async {
    await usePhone(tester);
    final app = await ring(tester);
    await tester.binding.handlePopRoute();
    await app.settle();
    expect(find.text('You missed a call from Dev.'), findsOneWidget);
    await tester.pump(const Duration(minutes: 10));
    expect(find.text('Incoming voice call'), findsNothing);

    // The chat offers it too.
    await app.tap(find.text('Anu'));
    await app.tap(find.text('Call back'));
    expect(find.text('Incoming voice call'), findsNothing);
    expect(find.text('End call'), findsOneWidget);
    await app.waitFor(find.text('Call ended'));
    await app.tap(find.text('Back to the chat'));
    expect(find.text('Voice call, 0:20'), findsOneWidget);
  });

  testWidgets('a call rings again after the app was closed', (tester) async {
    await usePhone(tester);
    final app = await ring(tester);
    await app.tap(find.text('Answer'));
    await app.kill();
    await app.launch();
    await app.waitFor(find.text('Incoming voice call'));
  });

  testWidgets('back never leaves a call in between', (tester) async {
    await usePhone(tester);
    final app = await ring(tester);
    await app.tap(find.text('Answer'));
    await tester.binding.handlePopRoute();
    await app.settle();
    expect(find.text('Call ended'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await app.settle();
    expect(find.text('Voice call, 0:20'), findsOneWidget);
    expect(app.saved.current!.nodeId, isNot('call'));
  });

  testWidgets('the captions hold while the app is in the background', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await ring(tester);
    await app.tap(find.text('Answer'));
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(const Duration(minutes: 1));
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await app.settle();
    expect(find.text('End call'), findsOneWidget);
    expect(find.text(_lines[2]), findsNothing);
    await app.waitFor(find.text('Call ended'));
  });

  group('with a recording', () {
    testWidgets('the captions follow it', (tester) async {
      await usePhone(tester);
      final app = await ring(tester, hasFile: true);
      final clip = app.clips[_asset]!;
      expect(clip.isPlaying, isFalse);
      await app.tap(find.text('Answer'));
      expect(clip.isPlaying, isTrue);
      await tester.pump(const Duration(seconds: 30));
      expect(find.text(_lines[1]), findsNothing);
      clip.moveTo(const Duration(seconds: 9));
      await tester.pump();
      expect(find.text(_lines[2]), findsOneWidget);
      clip.moveTo(const Duration(seconds: 10));
      await app.settle();
      expect(find.text('Call ended'), findsOneWidget);
      await app.tap(find.text('Back to the chat'));
      expect(clip.isDisposed, isTrue);
    });

    testWidgets('a broken file falls back to captions', (tester) async {
      await usePhone(tester);
      final app = await TestApp.start(tester, bundle: callStory(hasFile: true));
      app.brokenClips.add(_asset);
      await app.begin();
      await app.waitFor(find.text('Incoming voice call'));
      await app.tap(find.text('Answer'));
      await app.waitFor(find.text(_lines[1]));
      await app.waitFor(find.text('Call ended'));
    });
  });
}

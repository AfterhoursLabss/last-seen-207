import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_bundle.dart';
import '../../support/harness.dart';
import '../../support/story_files.dart';

const _transcript =
    "I'm inside the gate. There's a light on in the east wing. There is not "
    'supposed to be a light on.';
const _alt =
    'A dark corridor with a door at the end. Light comes from under the door, '
    'and there is the shadow of two feet.';
const _voice = 'assets/audio/voice_001.m4a';
const _image = 'assets/images/photo_001.webp';

FakeBundle mediaStory([Map<String, Object> files = const {}]) {
  final bundle = FakeBundle.story({
    'start': {
      'type': 'voice',
      'from': 'anu',
      'thread': 'anu',
      'clip': 'voice_001',
      'durationSec': 16,
      'transcript': _transcript,
      'next': 'photo',
    },
    'photo': {
      'type': 'image',
      'from': 'anu',
      'thread': 'anu',
      'asset': 'photo_001',
      'caption': 'tell me you see that',
      'alt': _alt,
      'next': 'end',
    },
    'end': end(),
  });
  bundle.files.addAll(files);
  return bundle;
}

/// A picture of 400x300, made on the spot.
Future<Uint8List> makePicture(WidgetTester tester) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(
      const Rect.fromLTWH(0, 0, 400, 300),
      Paint()..color = Colors.teal,
    );
    final image = await recorder.endRecording().toImage(400, 300);
    return image.toByteData(format: ui.ImageByteFormat.png);
  });
  return bytes!.buffer.asUint8List();
}

void main() {
  Future<TestApp> openChat(
    WidgetTester tester, {
    Map<String, Object> files = const {},
    Set<String> broken = const {},
  }) async {
    final app = await TestApp.start(tester, bundle: mediaStory(files));
    app.brokenClips.addAll(broken);
    await app.begin();
    await app.waitFor(find.text('Anu'));
    await app.tap(find.text('Anu'));
    await app.waitFor(find.text('tell me you see that'));
    // The end of the episode opens a panel, which moves the chat up.
    await app.waitFor(find.text('Continue'));
    return app;
  }

  testEverySize('a voice note and a photo without their files', (tester) async {
    await openChat(tester);
    expect(find.text('Voice note, 0:16'), findsOneWidget);
    expect(find.text(_transcript), findsOneWidget);
    expect(find.text(_alt), findsOneWidget);
    expect(find.byTooltip('Play voice note'), findsNothing);
  });

  testEverySize('a voice note with its file', (tester) async {
    await openChat(tester, files: {_voice: Uint8List(1)});
    expect(find.text(_transcript), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Play voice note'));
    await tester.pump();
  });

  testEverySize('the photo screen without the file', (tester) async {
    final app = await openChat(tester);
    await app.tap(find.text('Photo'));
    expect(find.widgetWithText(AppBar, 'Photo'), findsOneWidget);
    expect(find.text(_alt), findsOneWidget);
    expect(find.byTooltip('Zoom in'), findsNothing);
  });

  testEverySize('the photo screen with the file', (tester) async {
    final app = await openChat(
      tester,
      files: {_image: await makePicture(tester)},
    );
    await app.tap(find.bySemanticsLabel(_alt));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await app.settle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text(_alt), findsOneWidget);
  });

  testWidgets('a voice note plays, pauses and starts over', (tester) async {
    await usePhone(tester);
    final app = await openChat(tester, files: {_voice: Uint8List(1)});
    final clip = app.clips[_voice]!;
    expect(find.text('0:10'), findsOneWidget);
    await app.tap(find.byTooltip('Play voice note'));
    expect(clip.isPlaying, isTrue);
    clip.moveTo(const Duration(seconds: 4));
    await tester.pump();
    expect(find.text('0:04'), findsOneWidget);
    await app.tap(find.byTooltip('Pause voice note'));
    expect(clip.isPlaying, isFalse);
    await app.tap(find.byTooltip('Play voice note'));
    clip.moveTo(const Duration(seconds: 10));
    await tester.pump();
    expect(find.byTooltip('Play voice note'), findsOneWidget);
    expect(find.text('0:10'), findsOneWidget);
    await tester.pageBack();
    await app.settle();
    expect(clip.isDisposed, isTrue);
  });

  testWidgets('a broken voice note shows its words', (tester) async {
    await usePhone(tester);
    await openChat(tester, files: {_voice: Uint8List(1)}, broken: {_voice});
    expect(find.text('Voice note, 0:16'), findsOneWidget);
    expect(find.text(_transcript), findsOneWidget);
    expect(find.byTooltip('Play voice note'), findsNothing);
  });

  testWidgets('a broken picture shows its words', (tester) async {
    await usePhone(tester);
    final app = await openChat(tester, files: {_image: Uint8List(3)});
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await app.settle();
    expect(find.text(_alt), findsOneWidget);
    await app.tap(find.text(_alt));
    await app.settle();
    expect(find.widgetWithText(AppBar, 'Photo'), findsOneWidget);
    expect(find.text(_alt), findsOneWidget);
    expect(find.byTooltip('Zoom in'), findsNothing);
  });

  testWidgets('a photo zooms with the buttons and with two fingers', (
    tester,
  ) async {
    await usePhone(tester);
    final app = await openChat(
      tester,
      files: {_image: await makePicture(tester)},
    );
    await app.tap(find.bySemanticsLabel(_alt));
    final controller = tester
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!;
    double scale() => controller.value.getMaxScaleOnAxis();
    bool canZoom(String way) =>
        tester
            .widget<IconButton>(
              find.ancestor(
                of: find.byTooltip(way),
                matching: find.byType(IconButton),
              ),
            )
            .onPressed !=
        null;
    expect(canZoom('Zoom out'), isFalse);
    await app.tap(find.byTooltip('Zoom in'));
    expect(scale(), closeTo(1.5, 0.01));
    await app.tap(find.byTooltip('Zoom out'));
    expect(scale(), 1);
    expect(controller.value.getTranslation().x, 0);

    final center = tester.getCenter(find.byType(InteractiveViewer));
    final one = await tester.startGesture(center - const Offset(20, 0));
    final two = await tester.startGesture(center + const Offset(20, 0));
    await one.moveBy(const Offset(-80, 0));
    await two.moveBy(const Offset(80, 0));
    await one.up();
    await two.up();
    await app.settle();
    expect(scale(), greaterThan(2));
    for (var i = 0; i < 6 && canZoom('Zoom in'); i++) {
      await app.tap(find.byTooltip('Zoom in'));
    }
    expect(scale(), 5);
    expect(canZoom('Zoom in'), isFalse);
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/app/app.dart';
import 'package:last_seen_207/data/save_game.dart';
import 'package:last_seen_207/engine/clock.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/story_engine.dart';

import 'fake_bundle.dart';
import 'fake_clip_player.dart';
import 'fake_notifications.dart';
import 'memory_store.dart';
import 'visible_guidelines.dart';

/// The phone sizes every screen must work at, in dp.
const List<Size> phoneSizes = [Size(320, 640), Size(360, 800), Size(412, 915)];

/// The text scales every screen must work at.
const List<double> textScales = [1, 1.3, 2];

/// Runs [body] at every size and text scale.
///
/// A widget test fails on its own when something overflows. On top of that this
/// checks tap targets, labels and contrast at the end of [body].
void testEverySize(
  String description,
  Future<void> Function(WidgetTester tester) body,
) {
  for (final size in phoneSizes) {
    for (final scale in textScales) {
      testWidgets(
        '$description at ${size.width.toInt()}x${size.height.toInt()}, '
        'text x$scale',
        (tester) async {
          final semantics = tester.ensureSemantics();
          await usePhone(tester, size: size, textScale: scale);
          await body(tester);
          await expectAccessible(tester);
          semantics.dispose();
        },
      );
    }
  }
}

/// Tap targets of 48 dp, labels on everything that can be tapped, readable
/// text, no title that is cut off, and no word that is broken in two.
Future<void> expectAccessible(WidgetTester tester) async {
  final texts = find.byType(RichText);
  for (final text in tester.renderObjectList<RenderParagraph>(texts)) {
    // An address in a licence has nowhere to break.
    if (text.text.toPlainText().contains(RegExp('@|://'))) continue;
    // The least width a text can have is that of its longest word.
    final longestWord = text.getMinIntrinsicWidth(double.infinity);
    expect(
      longestWord,
      lessThanOrEqualTo(text.constraints.maxWidth + 0.5),
      reason: 'a word in "${text.text.toPlainText()}" does not fit on a line',
    );
  }
  final titles = find.descendant(
    of: find.byType(AppBar),
    matching: find.byType(RichText),
  );
  for (final title in tester.renderObjectList<RenderParagraph>(titles)) {
    expect(
      title.didExceedMaxLines,
      isFalse,
      reason: 'the title "${title.text.toPlainText()}" is cut off',
    );
  }
  await expectLater(tester, meetsGuideline(const VisibleTapTargets()));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(const VisibleTextContrast()));
}

/// Makes the test window a phone with a status bar and a gesture bar, and loads
/// the real fonts.
Future<void> usePhone(
  WidgetTester tester, {
  Size size = const Size(412, 915),
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  await loadFonts();
  // A tap that misses is a bug in the layout, or in the test.
  WidgetController.hitTestWarningShouldBeFatal = true;
  const ratio = 1.0;
  tester.view
    ..devicePixelRatio = ratio
    ..physicalSize = size * ratio
    ..padding = const FakeViewPadding(top: 24, bottom: 24)
    ..viewPadding = const FakeViewPadding(top: 24, bottom: 24);
  tester.platformDispatcher
    ..textScaleFactorTestValue = textScale
    ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
      disableAnimations: reduceMotion,
    );
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

bool _fontsLoaded = false;

/// Loads the fonts from `assets/`, and the icon font from the Flutter SDK. Text
/// has its real size then, instead of the test font's square letters.
Future<void> loadFonts() async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(File(path).readAsBytesSync());
  final sdk = Platform.environment['FLUTTER_ROOT'];
  final fonts = {
    'Figtree': 'assets/fonts/Figtree-Variable.ttf',
    'Tenor Sans': 'assets/fonts/TenorSans-Regular.ttf',
    if (sdk != null)
      'MaterialIcons':
          '$sdk/bin/cache/artifacts/material_fonts/'
          'MaterialIcons-Regular.otf',
  };
  for (final MapEntry(key: family, value: path) in fonts.entries) {
    await (FontLoader(family)..addFont(read(path))).load();
  }
}

/// The time inside a widget test. It moves when the test pumps.
class TesterClock implements Clock {
  /// Creates the clock.
  TesterClock(this._tester) : _start = _tester.binding.clock.now();

  final WidgetTester _tester;
  final DateTime _start;

  /// Added on top, to jump while the app is closed.
  Duration offset = Duration.zero;

  @override
  DateTime now() => DateTime(
    2027,
    1,
    5,
    2,
    7,
  ).add(_tester.binding.clock.now().difference(_start)).add(offset);
}

/// The whole app, running in a test.
class TestApp {
  TestApp._(
    this.tester,
    this.store,
    this.bundle,
    this.clock,
    this.rules,
    this.notifications,
  );

  /// Starts the app on a fresh phone.
  static Future<TestApp> start(
    WidgetTester tester, {
    FakeBundle? bundle,
    MemoryStore? store,
    int gems = 10,
    FakeNotifications? notifications,
  }) async {
    final app = TestApp._(
      tester,
      store ?? MemoryStore(),
      bundle ?? FakeBundle.realStory(),
      TesterClock(tester),
      GameRules(startingGems: gems),
      notifications ?? FakeNotifications(),
    );
    await app.launch();
    return app;
  }

  /// The tester.
  final WidgetTester tester;

  /// What is saved on the phone.
  final MemoryStore store;

  /// The app's assets.
  final FakeBundle bundle;

  /// The phone's clock.
  final TesterClock clock;

  /// Prices and starting values.
  final GameRules rules;

  /// The phone's notifications.
  final FakeNotifications notifications;

  /// The sounds and films the app opened, by asset.
  final Map<String, FakeClipPlayer> clips = {};

  /// Assets that turn out to be unplayable.
  final Set<String> brokenClips = {};

  int _launches = 0;

  /// Opens the app. Also used to open it again after [kill].
  Future<void> launch() async {
    await tester.pumpWidget(
      LastSeenApp(
        key: ValueKey(_launches++),
        dependencies: AppDependencies(
          bundle: bundle,
          store: store,
          clock: clock,
          rules: rules,
          notifications: notifications,
          makeClipPlayer: (asset) => clips[asset] = FakeClipPlayer(
            isBroken: brokenClips.contains(asset),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  /// Closes the app, like swiping it away. Nothing in memory is kept.
  Future<void> kill() => tester.pumpWidget(const SizedBox());

  /// What is saved right now.
  GameState get saved =>
      SaveGame.fromJson(jsonDecode(store.values['save']!)).state;

  /// Starts a new game from the intro.
  Future<void> begin() async {
    await tester.tap(find.text('Start'));
    await tester.pump();
  }

  /// Leaves the app, like pressing home. It stays in memory.
  Future<void> leave() async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
  }

  /// Comes back after [leave].
  Future<void> comeBack() async {
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle();
  }

  /// Lets time pass until [finder] finds something.
  Future<void> waitFor(
    Finder finder, {
    Duration timeout = const Duration(minutes: 3),
  }) async {
    const step = Duration(milliseconds: 200);
    var waited = Duration.zero;
    while (finder.evaluate().isEmpty) {
      if (waited > timeout) fail('waited $timeout for $finder');
      await tester.pump(step);
      waited += step;
    }
    await settle();
  }

  /// Lets short animations finish.
  Future<void> settle() async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
  }

  /// Scrolls to [finder] and taps it.
  Future<void> tap(Finder finder) async {
    // To the middle, where no floating button is in the way.
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pump();
    await tester.tap(finder);
    await settle();
  }
}

/// Reads a save, for tests that look into it.
SaveGame readSave(String text) {
  try {
    return SaveGame.fromJson(jsonDecode(text));
  } on DataFormatException catch (error) {
    fail('$error');
  }
}

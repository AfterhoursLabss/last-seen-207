import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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
    'Kalam': 'assets/fonts/Kalam-Regular.ttf',
    if (sdk != null)
      'MaterialIcons':
          '$sdk/bin/cache/artifacts/material_fonts/'
          'MaterialIcons-Regular.otf',
  };
  for (final MapEntry(key: family, value: path) in fonts.entries) {
    await (FontLoader(family)..addFont(read(path))).load();
  }
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/app/theme/palette.dart';

void main() {
  const palettes = {
    'light': Palette.light,
    'dark': Palette.dark,
    'midnight': Palette.midnight,
  };

  for (final MapEntry(key: name, value: colors) in palettes.entries) {
    void expectReadable(String what, Color text, Color on) {
      final ratio = contrastRatio(text, on);
      expect(
        ratio,
        greaterThanOrEqualTo(4.5),
        reason: '$what in $name is only ${ratio.toStringAsFixed(2)}:1',
      );
    }

    test('everything can be read in the $name theme', () {
      final surfaces = {
        'ground': colors.ground,
        'surface': colors.surface,
        'sunken': colors.sunken,
        'wall': colors.wall,
        'wallMark': colors.wallMark,
        'theirs': colors.theirs,
      };
      for (final MapEntry(key: where, value: surface) in surfaces.entries) {
        expectReadable('text on $where', colors.text, surface);
        expectReadable('soft on $where', colors.soft, surface);
        expectReadable('accent on $where', colors.accent, surface);
        expectReadable('moonText on $where', colors.moonText, surface);
        expectReadable('alert on $where', colors.alert, surface);
      }
      for (final (tone, person) in colors.people.indexed) {
        expectReadable('person $tone', person, colors.theirs);
        expectReadable('person $tone on ground', person, colors.ground);
      }
      expectReadable('onMine', colors.onMine, colors.mine);
      expectReadable('onMineSoft', colors.onMineSoft, colors.mine);
      expectReadable('onMoon', colors.onMoon, colors.moon);
      expectReadable('onQuiet', colors.onQuiet, colors.quiet);
      expectReadable('onBoard', colors.onBoard, colors.board);
      expectReadable('onBoard on the grain', colors.onBoard, colors.boardGrain);
      expectReadable('onCard', colors.onCard, colors.card);
      expectReadable('onCardSoft', colors.onCardSoft, colors.card);
      expectReadable('thread on a card', colors.onCard, colors.card);
    });
  }

  test('no screen uses a raw colour', () {
    final raw = RegExp(r'Color\(0x|Colors\.(?!transparent)|Color\.from');
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      if (file.path.contains('app/theme/')) continue;
      final lines = file.readAsLinesSync();
      for (final (index, line) in lines.indexed) {
        expect(
          raw.hasMatch(line),
          isFalse,
          reason: '${file.path}:${index + 1}: ${line.trim()}',
        );
      }
    }
  });
}

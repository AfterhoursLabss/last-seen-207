import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

void main() {
  const surfaces = {
    'ink': AppColors.ink,
    'dusk': AppColors.dusk,
    'liquid': AppColors.liquid,
  };
  const textColors = {
    'paper': AppColors.paper,
    'mist': AppColors.mist,
    'glowText': AppColors.glowText,
    'moon': AppColors.moon,
  };

  for (final surface in surfaces.entries) {
    for (final text in textColors.entries) {
      test('${text.key} text is readable on ${surface.key}', () {
        expect(
          contrastRatio(text.value, surface.value),
          greaterThanOrEqualTo(4.5),
        );
      });
    }
  }

  test('button text is readable on moon', () {
    expect(
      contrastRatio(AppColors.ink, AppColors.moon),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('readableOn lightens a colour only as far as it has to', () {
    final lightened = readableOn(AppColors.glow, AppColors.dusk);
    expect(contrastRatio(lightened, AppColors.dusk), greaterThanOrEqualTo(4.5));
    expect(readableOn(AppColors.moon, AppColors.dusk), AppColors.moon);
  });

  test('spacing, radii and sizes sit on the 8-point grid', () {
    const onGrid = [
      Space.x1,
      Space.x2,
      Space.x3,
      Space.x4,
      Space.x6,
      Space.x8,
      Radii.small,
      Radii.card,
      Radii.large,
      Sizes.tapTarget,
      Sizes.button,
      Sizes.icon,
      Sizes.avatar,
      Sizes.avatarLarge,
      Sizes.maxContentWidth,
    ];
    for (final value in onGrid) {
      expect(value % 8, 0, reason: '$value is off the grid');
    }
    expect(Space.half, 4);
  });

  test('line heights sit on the 4-point baseline', () {
    final styles = <TextStyle>[
      AppText.display,
      AppText.statement,
      AppText.title,
      AppText.heading,
      AppText.body,
      AppText.small,
    ];
    for (final style in styles) {
      final lineHeight = style.fontSize! * style.height!;
      expect((lineHeight / 4 - (lineHeight / 4).round()).abs(), lessThan(0.01));
    }
  });
}

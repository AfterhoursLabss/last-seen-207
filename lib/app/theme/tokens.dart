import 'package:flutter/material.dart';

/// Every colour in the app. Screens never use raw colours.
///
/// The first six are the AfterHours brand colours. The rest are blends of them,
/// made so that text reaches a contrast of at least 4.5:1 on every surface.
abstract final class AppColors {
  /// Background.
  static const Color ink = Color(0xFF15142B);

  /// Cards and received bubbles.
  static const Color dusk = Color(0xFF22204A);

  /// Player bubbles and quiet buttons.
  static const Color liquid = Color(0xFF3B3585);

  /// Accents that are not text: icons, lines and progress.
  static const Color glow = Color(0xFF7D74D8);

  /// The one thing to look at on a screen.
  static const Color moon = Color(0xFFFFD27A);

  /// Text on dark.
  static const Color paper = Color(0xFFF6F1E7);

  /// Accent text. [glow] mixed 40% towards [paper], because plain [glow] is
  /// only 3.9:1 on [dusk].
  static const Color glowText = Color(0xFFADA6DE);

  /// Secondary text. [paper] at 70% over [ink].
  static const Color mist = Color(0xFFB2AFAF);

  /// Borders and dividers. [glow] at half strength over [ink].
  static const Color line = Color(0xFF494482);

  /// Behind dialogs and sheets.
  static const Color scrim = Color(0xCC15142B);
}

/// Spacing on an 8-point grid. [half] is the only half step.
abstract final class Space {
  /// 4, for things that belong together.
  static const double half = 4;

  /// 8.
  static const double x1 = 8;

  /// 16, the standard gap and screen margin.
  static const double x2 = 16;

  /// 24.
  static const double x3 = 24;

  /// 32.
  static const double x4 = 32;

  /// 48.
  static const double x6 = 48;

  /// 64.
  static const double x8 = 64;
}

/// Corner radii.
abstract final class Radii {
  /// The pointed corner of a bubble.
  static const double tail = 4;

  /// Small marks, such as digit boxes.
  static const double small = 8;

  /// Bubbles and cards.
  static const double card = 16;

  /// Buttons and sheets.
  static const double large = 24;
}

/// Fixed sizes.
abstract final class Sizes {
  /// Smallest width and height of anything that can be tapped.
  static const double tapTarget = 48;

  /// Height of the main buttons.
  static const double button = 56;

  /// Height of the chat header, which has two lines of text.
  static const double chatHeader = 64;

  /// Small icons that sit inside a line of text.
  static const double iconSmall = 16;

  /// Standard icons.
  static const double icon = 24;

  /// Avatars in lists and the chat header.
  static const double avatar = 40;

  /// From this height on, a call has room for a large avatar. It grows with the
  /// text.
  static const double roomyHeight = 600;

  /// The avatar on a call screen.
  static const double avatarLarge = 96;

  /// Widest box for one character of a code.
  static const double digitBox = 56;

  /// Two buttons fit side by side from this width on. It grows with the text.
  static const double buttonPair = 184;

  /// The unread dot.
  static const double dot = 8;

  /// Thickness of borders and dividers.
  static const double hairline = 1;

  /// Text and controls never grow wider than this on a big screen.
  static const double maxContentWidth = 560;

  /// A bubble takes at most this share of the chat width.
  static const double bubbleShare = 0.8;

  /// A long list in a sheet takes at most this share of the screen height.
  static const double sheetShare = 0.7;

  /// The reply area takes at most this share of the screen height.
  static const double replyShare = 0.6;
}

/// Short, subtle movement.
abstract final class Motion {
  /// Presses and fades.
  static const Duration short = Duration(milliseconds: 160);

  /// A bubble sliding in, a panel changing.
  static const Duration medium = Duration(milliseconds: 240);

  /// One beat of the typing dots.
  static const Duration beat = Duration(milliseconds: 1200);

  /// One ring of a call.
  static const Duration ring = Duration(milliseconds: 2400);

  /// The one curve used everywhere.
  static const Curve curve = Curves.easeOutCubic;

  /// True when the phone asks apps to keep still.
  static bool isReduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [duration], or zero when the phone asks apps to keep still.
  static Duration of(BuildContext context, Duration duration) =>
      isReduced(context) ? Duration.zero : duration;
}

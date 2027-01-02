import 'package:flutter/material.dart';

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

  /// Small marks, such as digit boxes, and paper cards.
  static const double small = 8;

  /// Pictures inside a bubble.
  static const double picture = 12;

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
  static const double button = 52;

  /// The round buttons of a call.
  static const double callButton = 64;

  /// Icons.
  static const double icon = 24;

  /// Icons next to small text.
  static const double iconSmall = 16;

  /// Avatars next to messages in a group.
  static const double avatarSmall = 28;

  /// The avatar at the top of a chat.
  static const double avatar = 40;

  /// Avatars in the list of chats.
  static const double avatarList = 52;

  /// The avatar on a call and on a profile.
  static const double avatarLarge = 112;

  /// Widest box for one character of a code.
  static const double digitBox = 56;

  /// Two buttons fit side by side from this width on. It grows with the text.
  static const double buttonPair = 184;

  /// A small dot, such as a pin or a step.
  static const double dot = 8;

  /// Thickness of borders and dividers.
  static const double hairline = 1;

  /// Thickness of a line that has to be seen: a chosen card, a red thread.
  static const double stroke = 2;

  /// Text and controls never grow wider than this on a big screen.
  static const double maxContentWidth = 560;

  /// A bubble takes at most this share of the chat width.
  static const double bubbleShare = 0.8;

  /// A long list in a sheet takes at most this share of the screen height.
  static const double sheetShare = 0.7;

  /// The reply area takes at most this share of the screen height.
  static const double replyShare = 0.55;
}

/// Short, subtle movement.
abstract final class Motion {
  /// Presses and fades.
  static const Duration short = Duration(milliseconds: 160);

  /// A bubble sliding in, a panel changing, a new screen.
  static const Duration medium = Duration(milliseconds: 240);

  /// Something that deserves to be watched: a thread between two cards.
  static const Duration long = Duration(milliseconds: 700);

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

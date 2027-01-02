import 'package:flutter/material.dart';

/// The AfterHours brand colours. Everything else is made from them.
abstract final class Brand {
  /// Night.
  static const Color ink = Color(0xFF15142B);

  /// Dusk.
  static const Color dusk = Color(0xFF22204A);

  /// Deep violet.
  static const Color liquid = Color(0xFF3B3585);

  /// Light violet.
  static const Color glow = Color(0xFF7D74D8);

  /// The one thing to look at.
  static const Color moon = Color(0xFFFFD27A);

  /// Paper.
  static const Color paper = Color(0xFFF6F1E7);
}

/// Every colour of a theme. Screens take their colours from here, through
/// `context.colors`, and never use raw ones.
///
/// Text reaches a contrast of at least 4.5:1 on every surface it is used on. A
/// test checks that for all three palettes.
@immutable
final class Palette extends ThemeExtension<Palette> {
  const Palette._({
    required this.brightness,
    required this.ground,
    required this.surface,
    required this.sunken,
    required this.wall,
    required this.wallMark,
    required this.mine,
    required this.onMine,
    required this.onMineSoft,
    required this.theirs,
    required this.text,
    required this.soft,
    required this.accent,
    required this.line,
    required this.moon,
    required this.onMoon,
    required this.moonText,
    required this.alert,
    required this.quiet,
    required this.onQuiet,
    required this.scrim,
    required this.board,
    required this.boardGrain,
    required this.onBoard,
    required this.card,
    required this.onCard,
    required this.onCardSoft,
    required this.thread,
    required this.people,
  });

  /// Paper and ink.
  static const Palette light = Palette._(
    brightness: Brightness.light,
    ground: Color(0xFFFCFAF5),
    surface: Color(0xFFFFFFFF),
    sunken: Color(0xFFF1ECE1),
    wall: Color(0xFFEFE9DC),
    wallMark: Color(0xFFE2DAC8),
    mine: Brand.liquid,
    onMine: Color(0xFFFFFFFF),
    onMineSoft: Color(0xFFCFCBF2),
    theirs: Color(0xFFFFFFFF),
    text: Brand.ink,
    soft: Color(0xFF5B586F),
    accent: Color(0xFF4A42A3),
    line: Color(0xFFE2DACA),
    moon: Brand.moon,
    onMoon: Brand.ink,
    moonText: Color(0xFF7D5200),
    alert: Color(0xFFAE3028),
    quiet: Color(0xFFE6E2F5),
    onQuiet: Color(0xFF332D76),
    scrim: Color(0x9915142B),
    board: Color(0xFFCDB491),
    boardGrain: Color(0xFFC0A47E),
    onBoard: Color(0xFF2B1F12),
    card: Color(0xFFFFFCF3),
    onCard: Brand.ink,
    onCardSoft: Color(0xFF5B586F),
    thread: Color(0xFFB4281F),
    people: [
      Color(0xFF9A2F5E),
      Color(0xFF1F6B5C),
      Color(0xFF8A5200),
      Color(0xFF2F5F9E),
      Color(0xFF7A3FA0),
      Color(0xFF4F6A12),
      Color(0xFF1C6E86),
      Color(0xFFA2402A),
    ],
  );

  /// Night, for people who like the dark.
  static const Palette dark = Palette._(
    brightness: Brightness.dark,
    ground: Brand.ink,
    surface: Color(0xFF211F45),
    sunken: Color(0xFF1D1B3B),
    wall: Color(0xFF100F22),
    wallMark: Color(0xFF1C1A38),
    mine: Brand.liquid,
    onMine: Color(0xFFFFFFFF),
    onMineSoft: Color(0xFFC6C1EE),
    theirs: Color(0xFF272550),
    text: Brand.paper,
    soft: Color(0xFFB3B0C2),
    accent: Color(0xFFB4ADF2),
    line: Color(0xFF35326A),
    moon: Brand.moon,
    onMoon: Brand.ink,
    moonText: Brand.moon,
    alert: Color(0xFFFF9C90),
    quiet: Color(0xFF332F72),
    onQuiet: Color(0xFFF6F1E7),
    scrim: Color(0xCC0B0A17),
    board: Color(0xFF3A2C22),
    boardGrain: Color(0xFF322519),
    onBoard: Color(0xFFF1E4D2),
    card: Color(0xFFF4EDDC),
    onCard: Brand.ink,
    onCardSoft: Color(0xFF57546A),
    thread: Color(0xFFE0503F),
    people: [
      Color(0xFFF2A0C0),
      Color(0xFF7FD3BF),
      Color(0xFFF0B866),
      Color(0xFF93BDF2),
      Color(0xFFD2A6F0),
      Color(0xFFB7D26C),
      Color(0xFF7CCBE2),
      Color(0xFFF4A48E),
    ],
  );

  /// The three minutes at 2:07.
  static const Palette midnight = Palette._(
    brightness: Brightness.dark,
    ground: Color(0xFF07060E),
    surface: Color(0xFF15142B),
    sunken: Color(0xFF100F20),
    wall: Color(0xFF07060E),
    wallMark: Color(0xFF110F20),
    mine: Color(0xFF312B70),
    onMine: Color(0xFFFFFFFF),
    onMineSoft: Color(0xFFC6C1EE),
    theirs: Color(0xFF1A1833),
    text: Brand.paper,
    soft: Color(0xFFABA8BB),
    accent: Color(0xFFB4ADF2),
    line: Color(0xFF26244A),
    moon: Brand.moon,
    onMoon: Brand.ink,
    moonText: Brand.moon,
    alert: Color(0xFFFF9C90),
    quiet: Color(0xFF26224F),
    onQuiet: Color(0xFFF6F1E7),
    scrim: Color(0xE607060E),
    board: Color(0xFF3A2C22),
    boardGrain: Color(0xFF322519),
    onBoard: Color(0xFFF1E4D2),
    card: Color(0xFFF4EDDC),
    onCard: Brand.ink,
    onCardSoft: Color(0xFF57546A),
    thread: Color(0xFFE0503F),
    people: [
      Color(0xFFF2A0C0),
      Color(0xFF7FD3BF),
      Color(0xFFF0B866),
      Color(0xFF93BDF2),
      Color(0xFFD2A6F0),
      Color(0xFFB7D26C),
      Color(0xFF7CCBE2),
      Color(0xFFF4A48E),
    ],
  );

  /// Whether it is a light or a dark one.
  final Brightness brightness;

  /// Behind lists and pages.
  final Color ground;

  /// Cards, bars and sheets.
  final Color surface;

  /// Fields and things that lie a bit lower.
  final Color sunken;

  /// Behind the messages of a chat.
  final Color wall;

  /// The pattern on the wall.
  final Color wallMark;

  /// The player's bubbles.
  final Color mine;

  /// Text in the player's bubbles.
  final Color onMine;

  /// Times and ticks in the player's bubbles.
  final Color onMineSoft;

  /// Bubbles of the others.
  final Color theirs;

  /// Text.
  final Color text;

  /// Text that is less important.
  final Color soft;

  /// Links, icons and anything that can be touched.
  final Color accent;

  /// Borders and dividers.
  final Color line;

  /// The one thing to look at. Only ever one on a screen.
  final Color moon;

  /// Text on [moon].
  final Color onMoon;

  /// [moon] as a colour for text and icons.
  final Color moonText;

  /// Missed calls, wrong answers, and what cannot be undone.
  final Color alert;

  /// Buttons that are not the one thing to look at.
  final Color quiet;

  /// Text on [quiet].
  final Color onQuiet;

  /// Behind sheets and dialogs.
  final Color scrim;

  /// The wood of the evidence board.
  final Color board;

  /// The grain of the wood.
  final Color boardGrain;

  /// Text on the wood.
  final Color onBoard;

  /// A paper card on the board.
  final Color card;

  /// Handwriting on a card.
  final Color onCard;

  /// Less important words on a card.
  final Color onCardSoft;

  /// The red thread.
  final Color thread;

  /// The names of people in a group, by their `tone`.
  final List<Color> people;

  /// The colour of somebody's name.
  Color person(int tone) => people[tone % people.length];

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

/// The colours of the theme at this place.
extension PaletteOfContext on BuildContext {
  /// The palette.
  Palette get colors => Theme.of(this).extension<Palette>()!;
}

/// Contrast ratio between two colours, from 1 to 21 (WCAG 2).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final high = la > lb ? la : lb;
  final low = la > lb ? lb : la;
  return (high + 0.05) / (low + 0.05);
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:last_seen_207/app/theme/page_transition.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// Font families bundled with the app.
abstract final class AppFonts {
  /// Headings.
  static const String heading = 'Tenor Sans';

  /// Everything else.
  static const String text = 'Figtree';

  /// What somebody wrote by hand.
  static const String hand = 'Kalam';
}

/// Every text style in the app. They have no colour: text takes the one of its
/// place, and `.tint` gives it another.
abstract final class AppText {
  static TextStyle _style(
    String family,
    double size,
    double height, [
    FontWeight weight = FontWeight.w400,
  ]) => TextStyle(
    fontFamily: family,
    fontSize: size,
    height: height / size,
    fontWeight: weight,
    fontVariations: family == AppFonts.text
        ? [FontVariation.weight(weight.value.toDouble())]
        : null,
    letterSpacing: 0,
  );

  /// The name of the game, and the clock at 2:07.
  static final TextStyle display = _style(AppFonts.heading, 40, 48);

  /// The last words of a day, and other lines that deserve the whole screen.
  static final TextStyle statement = _style(AppFonts.heading, 28, 40);

  /// Screen titles.
  static final TextStyle title = _style(AppFonts.heading, 24, 32);

  /// Card and section headings.
  static final TextStyle heading = _style(AppFonts.heading, 20, 28);

  /// Reading text.
  static final TextStyle body = _style(AppFonts.text, 16, 24);

  /// Messages.
  static final TextStyle message = _style(AppFonts.text, 16, 22);

  /// A message that is nothing but emojis.
  static final TextStyle emoji = _style(AppFonts.text, 40, 48);

  /// What is said in a call. Large, because it is read while it is spoken.
  static final TextStyle caption = _style(AppFonts.text, 20, 28);

  /// One character of a code.
  static final TextStyle code = _style(
    AppFonts.text,
    28,
    32,
    FontWeight.w600,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  /// Names, and anything in a list that must stand out.
  static final TextStyle strong = _style(
    AppFonts.text,
    16,
    24,
    FontWeight.w600,
  );

  /// Buttons.
  static final TextStyle button = _style(
    AppFonts.text,
    16,
    24,
    FontWeight.w600,
  );

  /// Secondary text.
  static final TextStyle small = _style(AppFonts.text, 14, 20);

  /// Secondary text that must stand out.
  static final TextStyle smallStrong = _style(
    AppFonts.text,
    14,
    20,
    FontWeight.w600,
  );

  /// Times, and labels under icons. The smallest text in the app.
  static final TextStyle tiny = _style(AppFonts.text, 12, 16);

  /// [tiny], when it must stand out.
  static final TextStyle tinyStrong = _style(
    AppFonts.text,
    12,
    16,
    FontWeight.w600,
  );

  /// Handwriting on cards and sheets of paper.
  static final TextStyle hand = _style(AppFonts.hand, 16, 24);

  /// Large handwriting.
  static final TextStyle handLarge = _style(AppFonts.hand, 28, 40);
}

/// Gives a text style a colour.
extension TintedText on TextStyle {
  /// The same style in [color].
  TextStyle tint(Color color) => copyWith(color: color);
}

/// Builds the theme for [palette].
ThemeData buildAppTheme(Palette palette) {
  final isDark = palette.brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: palette.brightness,
    primary: palette.moon,
    onPrimary: palette.onMoon,
    secondary: palette.quiet,
    onSecondary: palette.onQuiet,
    tertiary: palette.accent,
    onTertiary: palette.ground,
    error: palette.alert,
    onError: palette.ground,
    surface: palette.ground,
    onSurface: palette.text,
    onSurfaceVariant: palette.soft,
    surfaceContainerLowest: palette.ground,
    surfaceContainerLow: palette.surface,
    surfaceContainer: palette.surface,
    surfaceContainerHigh: palette.surface,
    surfaceContainerHighest: palette.surface,
    outline: palette.line,
    outlineVariant: palette.line,
    scrim: palette.scrim,
    surfaceTint: Colors.transparent,
  );

  const buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(Radii.large)),
  );
  const buttonPadding = EdgeInsets.symmetric(
    horizontal: Space.x3,
    vertical: Space.x1,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: palette.brightness,
    extensions: [palette],
    colorScheme: scheme,
    fontFamily: AppFonts.text,
    scaffoldBackgroundColor: palette.ground,
    canvasColor: palette.ground,
    splashFactory: InkRipple.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: SlidePageTransitionsBuilder()},
    ),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    textTheme: TextTheme(
      displayLarge: AppText.display,
      displayMedium: AppText.display,
      displaySmall: AppText.statement,
      headlineLarge: AppText.statement,
      headlineMedium: AppText.statement,
      headlineSmall: AppText.title,
      titleLarge: AppText.title,
      titleMedium: AppText.strong,
      titleSmall: AppText.smallStrong,
      bodyLarge: AppText.body,
      bodyMedium: AppText.body,
      bodySmall: AppText.small,
      labelLarge: AppText.button,
      labelMedium: AppText.small,
      labelSmall: AppText.tiny,
    ).apply(bodyColor: palette.text, displayColor: palette.text),
    iconTheme: IconThemeData(color: palette.text, size: Sizes.icon),
    appBarTheme: AppBarTheme(
      backgroundColor: palette.ground,
      foregroundColor: palette.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AppText.title.tint(palette.text),
      systemOverlayStyle: systemBars(palette),
    ),
    dividerTheme: DividerThemeData(
      color: palette.line,
      thickness: Sizes.hairline,
      space: Sizes.hairline,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: palette.moon,
        foregroundColor: palette.onMoon,
        disabledBackgroundColor: palette.sunken,
        disabledForegroundColor: palette.soft,
        minimumSize: const Size(Sizes.tapTarget, Sizes.button),
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: AppText.button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.text,
        minimumSize: const Size(Sizes.tapTarget, Sizes.tapTarget),
        padding: buttonPadding,
        shape: buttonShape,
        side: BorderSide(color: palette.line),
        textStyle: AppText.button,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: palette.accent,
        minimumSize: const Size(Sizes.tapTarget, Sizes.tapTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.x2,
          vertical: Space.x1,
        ),
        shape: buttonShape,
        textStyle: AppText.button,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: palette.text,
        disabledForegroundColor: palette.soft,
        minimumSize: const Size.square(Sizes.tapTarget),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.surface,
      modalBarrierColor: palette.scrim,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.large)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: palette.surface,
      elevation: 0,
      indicatorColor: palette.quiet,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => AppText.tinyStrong.tint(
          states.contains(WidgetState.selected) ? palette.text : palette.soft,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: Sizes.icon,
          color: states.contains(WidgetState.selected)
              ? palette.onQuiet
              : palette.soft,
        ),
      ),
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.x2),
      minVerticalPadding: Space.x1,
      titleTextStyle: AppText.body.tint(palette.text),
      subtitleTextStyle: AppText.small.tint(palette.soft),
      leadingAndTrailingTextStyle: AppText.small.tint(palette.soft),
      iconColor: palette.accent,
      textColor: palette.text,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? palette.onMine
            : palette.soft,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? (isDark ? Brand.glow : palette.mine)
            : palette.sunken,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.transparent
            : palette.soft,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: palette.accent,
      inactiveTrackColor: palette.line,
      thumbColor: palette.accent,
      overlayColor: palette.quiet,
      trackHeight: Space.half,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: palette.accent,
      linearTrackColor: palette.line,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: palette.accent,
      selectionColor: palette.quiet,
      selectionHandleColor: palette.accent,
    ),
  );
}

/// Status and navigation bar: icons that can be seen on [palette], and nothing
/// drawn behind them.
SystemUiOverlayStyle systemBars(Palette palette) {
  final isDark = palette.brightness == Brightness.dark;
  final icons = isDark ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: icons,
    statusBarBrightness: palette.brightness,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: icons,
    systemNavigationBarContrastEnforced: false,
  );
}

/// A filled button that is not the one thing to look at.
ButtonStyle quietButtonStyle(BuildContext context) => FilledButton.styleFrom(
  backgroundColor: context.colors.quiet,
  foregroundColor: context.colors.onQuiet,
);

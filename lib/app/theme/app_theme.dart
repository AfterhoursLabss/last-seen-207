import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:last_seen_207/app/theme/page_transition.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// Font families bundled with the app.
abstract final class AppFonts {
  /// Headings.
  static const String heading = 'Tenor Sans';

  /// Everything else.
  static const String text = 'Figtree';
}

/// Every text style in the app.
abstract final class AppText {
  static TextStyle _figtree(
    double size,
    double height, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.paper,
  }) => TextStyle(
    fontFamily: AppFonts.text,
    fontSize: size,
    height: height / size,
    fontWeight: weight,
    fontVariations: [FontVariation.weight(weight.value.toDouble())],
    color: color,
    letterSpacing: 0,
  );

  static TextStyle _tenor(double size, double height) => TextStyle(
    fontFamily: AppFonts.heading,
    fontSize: size,
    height: height / size,
    fontWeight: FontWeight.w400,
    color: AppColors.paper,
    letterSpacing: 0,
  );

  /// The name of the game, and nothing else.
  static final TextStyle display = _tenor(40, 48);

  /// The cliffhanger and other lines that deserve the whole screen.
  static final TextStyle statement = _tenor(28, 40);

  /// Screen titles.
  static final TextStyle title = _tenor(24, 32);

  /// Card and section headings.
  static final TextStyle heading = _tenor(20, 24);

  /// Messages and reading text.
  static final TextStyle body = _figtree(16, 24);

  /// What is said in a call. Large, because it is read while it is spoken.
  static final TextStyle caption = _figtree(20, 28);

  /// One character of a code.
  static final TextStyle code = _figtree(28, 32, weight: FontWeight.w600);

  /// Names, and anything in a list that must stand out.
  static final TextStyle bodyStrong = _figtree(16, 24, weight: FontWeight.w600);

  /// Buttons.
  static final TextStyle button = _figtree(16, 24, weight: FontWeight.w600);

  /// Secondary text.
  static final TextStyle small = _figtree(14, 20, color: AppColors.mist);

  /// A running clock. Every digit is equally wide, so it does not jitter.
  static final TextStyle countdown = _figtree(
    24,
    32,
    weight: FontWeight.w600,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  /// Labels under the tab icons. The smallest text in the app.
  static final TextStyle tab = _figtree(12, 16, weight: FontWeight.w600);

  /// Secondary text that must stand out.
  static final TextStyle smallStrong = _figtree(
    14,
    20,
    weight: FontWeight.w600,
    color: AppColors.glowText,
  );
}

/// Builds the one theme the app has. It is dark, always.
ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.moon,
    onPrimary: AppColors.ink,
    secondary: AppColors.liquid,
    onSecondary: AppColors.paper,
    tertiary: AppColors.glow,
    onTertiary: AppColors.ink,
    error: AppColors.paper,
    onError: AppColors.ink,
    surface: AppColors.ink,
    onSurface: AppColors.paper,
    onSurfaceVariant: AppColors.mist,
    surfaceContainerLowest: AppColors.ink,
    surfaceContainerLow: AppColors.dusk,
    surfaceContainer: AppColors.dusk,
    surfaceContainerHigh: AppColors.dusk,
    surfaceContainerHighest: AppColors.dusk,
    outline: AppColors.line,
    outlineVariant: AppColors.line,
    scrim: AppColors.scrim,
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
    brightness: Brightness.dark,
    colorScheme: scheme,
    fontFamily: AppFonts.text,
    scaffoldBackgroundColor: AppColors.ink,
    canvasColor: AppColors.ink,
    splashFactory: InkRipple.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadePageTransitionsBuilder()},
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
      titleMedium: AppText.bodyStrong,
      titleSmall: AppText.smallStrong,
      bodyLarge: AppText.body,
      bodyMedium: AppText.body,
      bodySmall: AppText.small,
      labelLarge: AppText.button,
      labelMedium: AppText.small,
      labelSmall: AppText.small,
    ),
    iconTheme: const IconThemeData(color: AppColors.paper, size: Sizes.icon),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.ink,
      foregroundColor: AppColors.paper,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AppText.title,
      systemOverlayStyle: systemBars,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.line,
      thickness: Sizes.hairline,
      space: Sizes.hairline,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.moon,
        foregroundColor: AppColors.ink,
        disabledBackgroundColor: AppColors.dusk,
        disabledForegroundColor: AppColors.mist,
        minimumSize: const Size(Sizes.tapTarget, Sizes.button),
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: AppText.button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.paper,
        minimumSize: const Size(Sizes.tapTarget, Sizes.tapTarget),
        padding: buttonPadding,
        shape: buttonShape,
        side: const BorderSide(color: AppColors.glow),
        textStyle: AppText.button,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.glowText,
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
        foregroundColor: AppColors.paper,
        minimumSize: const Size.square(Sizes.tapTarget),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.dusk,
      modalBarrierColor: AppColors.scrim,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.large)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.dusk,
      elevation: 0,
      indicatorColor: AppColors.liquid,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => AppText.tab.copyWith(
          color: states.contains(WidgetState.selected)
              ? AppColors.paper
              : AppColors.mist,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: Sizes.icon,
          color: states.contains(WidgetState.selected)
              ? AppColors.paper
              : AppColors.mist,
        ),
      ),
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.x2),
      minVerticalPadding: Space.x1,
      titleTextStyle: AppText.body,
      subtitleTextStyle: AppText.small,
      leadingAndTrailingTextStyle: AppText.bodyStrong,
      iconColor: AppColors.glowText,
      textColor: AppColors.paper,
      selectedColor: AppColors.paper,
      selectedTileColor: AppColors.liquid,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.paper
            : AppColors.mist,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.glow
            : AppColors.ink,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(AppColors.glow),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.glow,
      linearTrackColor: AppColors.line,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.moon,
      selectionColor: AppColors.liquid,
      selectionHandleColor: AppColors.glow,
    ),
  );
}

/// Status and navigation bar colours: light icons, and nothing drawn behind.
const SystemUiOverlayStyle systemBars = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.light,
  systemNavigationBarContrastEnforced: false,
);

/// A filled button that is not the one thing to look at.
final ButtonStyle quietButtonStyle = FilledButton.styleFrom(
  backgroundColor: AppColors.liquid,
  foregroundColor: AppColors.paper,
);

/// Contrast ratio between two colours, from 1 to 21 (WCAG 2).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final high = la > lb ? la : lb;
  final low = la > lb ? lb : la;
  return (high + 0.05) / (low + 0.05);
}

/// [color] as text on [background], lightened towards paper only as far as
/// needed to reach 4.5:1. Used for the character colours in the story files.
Color readableOn(Color color, Color background) {
  for (var step = 0; step <= 10; step++) {
    final mixed = Color.lerp(color, AppColors.paper, step / 10)!;
    if (contrastRatio(mixed, background) >= 4.5) return mixed;
  }
  return AppColors.paper;
}

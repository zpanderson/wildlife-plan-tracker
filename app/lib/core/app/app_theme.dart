import 'package:material_ui/material_ui.dart';

/// Seed for both the light and the dark color scheme.
const appSeedColor = Color(0xFF2E7D32);

// ---------------------------------------------------------------------------
// Spacing (S08-1; ux-review.md 3.1)

/// The app's spacing scale, on a 4-point grid, and where each step is used
/// (S08-1). Screens take their gaps from here rather than choosing their
/// own.
abstract final class AppSpace {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Between a screen's edge and its content.
  static const double screenEdge = l;

  /// Inside a card.
  static const double cardPadding = l;

  /// Between two cards.
  static const double betweenCards = m;

  /// Between two sections of a screen.
  static const double betweenSections = xl;

  /// Between two fields of a form.
  static const double betweenFields = m;

  /// Between a label line and its value.
  static const double labelGap = xs;

  /// The smallest touch target, in both directions (NFR-5).
  static const double minTarget = 48;

  /// The height of a primary action: Save, Build PDF, Next.
  static const double primaryAction = 56;

  /// The corner radius of a card.
  static const double cardRadius = 12;
}

// ---------------------------------------------------------------------------
// Type (S08-1; ux-review.md 3.2)

/// The seven type roles of ux-review.md 3.2, as names for the Material text
/// theme's styles (S08-1). Nothing is below 14 sp.
///
/// | Role | Size and weight | From |
/// | --- | --- | --- |
/// | Screen title | 22 regular | `titleLarge` (the app bar's) |
/// | Figure | 32 medium | `headlineLarge` |
/// | Section | 18 medium | `titleMedium` at 18 |
/// | Row title | 16 medium | `titleMedium` |
/// | Body | 16 regular | `bodyLarge` |
/// | Secondary | 14 regular, gray | `bodyMedium` in `onSurfaceVariant` |
/// | Label | 14 medium | `labelLarge` |
///
/// `titleMedium` itself stays Material's 16 medium: dropdowns show their
/// value in it, and a value reads as body text, not a heading.
extension AppTextRoles on ThemeData {
  TextStyle? get screenTitleText => textTheme.titleLarge;
  TextStyle? get figureText => textTheme.headlineLarge;
  TextStyle? get sectionText =>
      textTheme.titleMedium?.copyWith(fontSize: 18, height: 24 / 18);
  TextStyle? get rowTitleText => textTheme.titleMedium;
  TextStyle? get bodyText => textTheme.bodyLarge;
  TextStyle? get secondaryText =>
      textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant);
  TextStyle? get labelText => textTheme.labelLarge;
}

/// The smallest size of any text style (ux-review.md 3.2).
const double minTextSize = 14;

TextTheme _textTheme(TextTheme base) => base.copyWith(
  headlineLarge: base.headlineLarge?.copyWith(
    fontSize: 32,
    fontWeight: FontWeight.w500,
  ),
  bodySmall: base.bodySmall?.copyWith(fontSize: minTextSize, height: 20 / 14),
  labelMedium: base.labelMedium?.copyWith(
    fontSize: minTextSize,
    height: 20 / 14,
  ),
  labelSmall: base.labelSmall?.copyWith(fontSize: minTextSize, height: 20 / 14),
);

// ---------------------------------------------------------------------------
// Color roles (S08-1; ux-review.md 3.3, Q286, Q288)

/// The four status roles of ux-review.md 3.3 (S08-1): each a strong
/// foreground on its background, at least 4.5 to 1 in both themes (pinned
/// by `test/core/app/app_theme_test.dart`). Status never rests on color
/// alone: each has its icon or word.
///
/// - Done (met, done): a dark green fill, white text and a check.
/// - Progress (started, in progress): an outline and neutral text.
/// - Advice (recommendations, mismatches): an amber tint and an "i". The
///   scheme's tertiary roles are this amber, so the old cyan is retired.
/// - Problem (what blocks a save, destructive actions): Material's error
///   red, and nothing else is red (Q288).
@immutable
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  const AppStatusColors({
    required this.done,
    required this.onDone,
    required this.progressOutline,
    required this.onProgress,
    required this.advice,
    required this.onAdvice,
    required this.problem,
    required this.onProblem,
  });

  /// The roles of [scheme]: advice and problem from its tertiary and error
  /// containers, done and progress as below.
  factory AppStatusColors.of(ColorScheme scheme) => AppStatusColors(
    done: scheme.brightness == Brightness.light ? _doneLight : _doneDark,
    onDone: Colors.white,
    progressOutline: scheme.outline,
    onProgress: scheme.onSurface,
    advice: scheme.tertiaryContainer,
    onAdvice: scheme.onTertiaryContainer,
    problem: scheme.errorContainer,
    onProblem: scheme.onErrorContainer,
  );

  /// The roles of [context]'s theme.
  static AppStatusColors read(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppStatusColors>() ??
        AppStatusColors.of(theme.colorScheme);
  }

  static const _doneLight = Color(0xFF1B5E20);
  static const _doneDark = Color(0xFF2E7D32);

  final Color done;
  final Color onDone;
  final Color progressOutline;
  final Color onProgress;
  final Color advice;
  final Color onAdvice;
  final Color problem;
  final Color onProblem;

  @override
  AppStatusColors copyWith({
    Color? done,
    Color? onDone,
    Color? progressOutline,
    Color? onProgress,
    Color? advice,
    Color? onAdvice,
    Color? problem,
    Color? onProblem,
  }) => AppStatusColors(
    done: done ?? this.done,
    onDone: onDone ?? this.onDone,
    progressOutline: progressOutline ?? this.progressOutline,
    onProgress: onProgress ?? this.onProgress,
    advice: advice ?? this.advice,
    onAdvice: onAdvice ?? this.onAdvice,
    problem: problem ?? this.problem,
    onProblem: onProblem ?? this.onProblem,
  );

  @override
  AppStatusColors lerp(AppStatusColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppStatusColors(
      done: mix(done, other.done),
      onDone: mix(onDone, other.onDone),
      progressOutline: mix(progressOutline, other.progressOutline),
      onProgress: mix(onProgress, other.onProgress),
      advice: mix(advice, other.advice),
      onAdvice: mix(onAdvice, other.onAdvice),
      problem: mix(problem, other.problem),
      onProblem: mix(onProblem, other.onProblem),
    );
  }
}

/// The advice amber, as the scheme's tertiary roles (S08-1, Q288): text in
/// [ColorScheme.tertiary] on a surface or card, and boxes in
/// [ColorScheme.tertiaryContainer] with [ColorScheme.onTertiaryContainer].
({Color tertiary, Color onTertiary, Color container, Color onContainer})
adviceAmber(Brightness brightness) => switch (brightness) {
  Brightness.light => (
    tertiary: const Color(0xFF795900),
    onTertiary: Colors.white,
    container: const Color(0xFFFFE9B8),
    onContainer: const Color(0xFF4A3600),
  ),
  Brightness.dark => (
    tertiary: const Color(0xFFF2C05C),
    onTertiary: const Color(0xFF402D00),
    container: const Color(0xFF4F3B00),
    onContainer: const Color(0xFFFFDFA0),
  ),
};

/// The app's color scheme for [brightness]: Material 3 from [appSeedColor],
/// with the tertiary roles as the advice amber (S08-1).
ColorScheme appColorScheme(Brightness brightness) {
  final amber = adviceAmber(brightness);
  return ColorScheme.fromSeed(
    seedColor: appSeedColor,
    brightness: brightness,
  ).copyWith(
    tertiary: amber.tertiary,
    onTertiary: amber.onTertiary,
    tertiaryContainer: amber.container,
    onTertiaryContainer: amber.onContainer,
  );
}

/// The color of a card on [scheme]: white in light mode, for sunlight
/// (Q286), and the low container in dark mode.
Color appCardColor(ColorScheme scheme) => scheme.brightness == Brightness.light
    ? Colors.white
    : scheme.surfaceContainerLow;

/// A card's shape: [AppSpace.cardRadius] corners and a 1 dp outline.
RoundedRectangleBorder appCardShape(ColorScheme scheme) =>
    RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpace.cardRadius),
      side: BorderSide(color: scheme.outlineVariant),
    );

// ---------------------------------------------------------------------------
// The themes

/// Material 3 theme for [brightness], built from [appSeedColor] with the
/// tokens above (S08-1).
///
/// `materialTapTargetSize` stays at its padded default so controls are at
/// least 48 dp (NFR-5).
ThemeData buildAppTheme(Brightness brightness) {
  final scheme = appColorScheme(brightness);
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    textTheme: _textTheme(base.textTheme),
    // Cards: white with an outline and no shadow in light mode (Q286).
    cardTheme: CardThemeData(
      color: appCardColor(scheme),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: appCardShape(scheme),
    ),
    extensions: [AppStatusColors.of(scheme)],
  );
}

final ThemeData lightTheme = buildAppTheme(Brightness.light);

/// The app's dark theme; the tally is always dark, built from it (S07-9
/// AC2, D62).
final ThemeData darkTheme = buildAppTheme(Brightness.dark);

import 'package:material_ui/material_ui.dart';

/// Seed for both the light and the dark color scheme.
const appSeedColor = Color(0xFF2E7D32);

/// Material 3 theme for [brightness], built from [appSeedColor].
///
/// `materialTapTargetSize` stays at its padded default so controls are at
/// least 48 dp (NFR-5).
ThemeData buildAppTheme(Brightness brightness) => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: appSeedColor,
    brightness: brightness,
  ),
);

final ThemeData lightTheme = buildAppTheme(Brightness.light);

/// The app's dark theme; the tally is always dark, built from it (S07-9
/// AC2, D62).
final ThemeData darkTheme = buildAppTheme(Brightness.dark);

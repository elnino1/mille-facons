import 'package:material_ui/material_ui.dart';

/// Calm, neutral palette. Place-value colors follow the Montessori convention
/// (units green, tens blue, hundreds red), always paired with a shape.
class AppColors {
  static const background = Color(0xFFF5F3EE);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF2E3A4B);
  static const inkSoft = Color(0xFF6B7788);
  static const line = Color(0xFFDAD6CB);
  static const accent = Color(0xFF5C8FB5);
  static const accentSoft = Color(0xFFDCE8F1);
  static const warm = Color(0xFFE9B96A);
  static const warmSoft = Color(0xFFF7E8C8);
  static const skin = Color(0xFFF1C9A5);
  static const skinDown = Color(0xFFD9AE8A);
  static const gold = Color(0xFFE6B84F);

  /// The unknown ("?") of an equation: a soft violet, never red.
  static const question = Color(0xFF7B5CC4);
  static const questionSoft = Color(0xFFEAE3F7);

  static const unit = Color(0xFF6DBB8A);
  static const ten = Color(0xFF6BA3D6);
  static const hundred = Color(0xFFE28B86);

  /// 0 = units, 1 = tens, 2 = hundreds.
  static Color placeValue(int place) =>
      place == 0 ? unit : (place == 1 ? ten : (place == 2 ? hundred : unit));
}

/// Bundled font (SIL Open Font License), used app-wide.
const appFontFamily = 'Nunito';

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: Brightness.light,
    surface: AppColors.surface,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: appFontFamily,
    scaffoldBackgroundColor: AppColors.background,
    textTheme: const TextTheme(
      displayLarge: TextStyle(fontSize: 96, fontWeight: FontWeight.w600, color: AppColors.ink),
      headlineMedium: TextStyle(fontSize: 34, fontWeight: FontWeight.w600, color: AppColors.ink),
      titleLarge: TextStyle(fontSize: 26, fontWeight: FontWeight.w600, color: AppColors.ink),
      bodyLarge: TextStyle(fontSize: 22, color: AppColors.ink),
      bodyMedium: TextStyle(fontSize: 18, color: AppColors.ink),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      foregroundColor: AppColors.ink,
    ),
  );
}

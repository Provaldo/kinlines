import 'package:circles/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Material 3 theme built only from tokens. Light and dark from day 1.
abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppTokens.seedColor,
      brightness: brightness,
    ),
  );
}

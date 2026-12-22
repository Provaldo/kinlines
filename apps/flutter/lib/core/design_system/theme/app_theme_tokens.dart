import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Theme-dependent tokens that Material's ColorScheme has no slot for
/// (status colors, circle accents, extra surface steps, the brand gradient).
/// Read them with `context.tokens`. Theme-independent tokens (AppSpacing,
/// AppRadius, AppSizes, AppDurations) are used directly.
@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const new({
    required this.colors,
    required this.status,
    required this.accents,
    required this.gradient,
  });

  /// The tokens of a colour theme (F-026, ADR-0029). Status and circle
  /// colors keep their hue in every theme; a theme may deepen or lighten
  /// them to stay readable on its surfaces.
  factory of(AppColorTheme theme, Brightness brightness) {
    final palette = AppThemePalette.of(theme);
    final isDark = brightness == Brightness.dark;
    return AppThemeTokens(
      colors: isDark ? palette.dark : palette.light,
      status: isDark ? palette.darkStatus : palette.lightStatus,
      accents: isDark ? palette.darkAccents : palette.lightAccents,
      gradient: palette.gradient,
    );
  }

  static const dark = AppThemeTokens(
    colors: AppColors.dark,
    status: AppStatusColors.dark,
    accents: AppAccentColors.dark,
    gradient: AppGradients.brand,
  );

  static const light = AppThemeTokens(
    colors: AppColors.light,
    status: AppStatusColors.light,
    accents: AppAccentColors.light,
    gradient: AppGradients.brand,
  );

  final AppColors colors;
  final AppStatusColors status;
  final AppAccentColors accents;

  /// The main call-to-action gradient (one per screen).
  final LinearGradient gradient;

  @override
  AppThemeTokens copyWith({
    AppColors? colors,
    AppStatusColors? status,
    AppAccentColors? accents,
    LinearGradient? gradient,
  }) => AppThemeTokens(
    colors: colors ?? this.colors,
    status: status ?? this.status,
    accents: accents ?? this.accents,
    gradient: gradient ?? this.gradient,
  );

  @override
  AppThemeTokens lerp(AppThemeTokens? other, double t) {
    if (other == null) return this;
    return AppThemeTokens(
      colors: colors.lerp(other.colors, t),
      status: status.lerp(other.status, t),
      accents: accents.lerp(other.accents, t),
      gradient: LinearGradient.lerp(gradient, other.gradient, t)!,
    );
  }
}

extension AppThemeTokensX on BuildContext {
  /// Theme-dependent design tokens. See [AppThemeTokens].
  AppThemeTokens get tokens => Theme.of(this).extension<AppThemeTokens>()!;
}

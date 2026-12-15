import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Theme-dependent tokens that Material's ColorScheme has no slot for
/// (status colors, circle accents, extra surface steps). Read them with
/// `context.tokens`. Theme-independent tokens (AppSpacing, AppRadius,
/// AppSizes, AppDurations, AppGradients) are used directly.
@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const new({
    required this.colors,
    required this.status,
    required this.accents,
  });

  static const dark = AppThemeTokens(
    colors: AppColors.dark,
    status: AppStatusColors.dark,
    accents: AppAccentColors.dark,
  );

  static const light = AppThemeTokens(
    colors: AppColors.light,
    status: AppStatusColors.light,
    accents: AppAccentColors.light,
  );

  final AppColors colors;
  final AppStatusColors status;
  final AppAccentColors accents;

  @override
  AppThemeTokens copyWith({
    AppColors? colors,
    AppStatusColors? status,
    AppAccentColors? accents,
  }) => AppThemeTokens(
    colors: colors ?? this.colors,
    status: status ?? this.status,
    accents: accents ?? this.accents,
  );

  @override
  AppThemeTokens lerp(AppThemeTokens? other, double t) {
    if (other == null) return this;
    return AppThemeTokens(
      colors: colors.lerp(other.colors, t),
      status: status.lerp(other.status, t),
      accents: accents.lerp(other.accents, t),
    );
  }
}

extension AppThemeTokensX on BuildContext {
  /// Theme-dependent design tokens. See [AppThemeTokens].
  AppThemeTokens get tokens => Theme.of(this).extension<AppThemeTokens>()!;
}

import 'package:kinlines/core/design_system/theme/app_theme_tokens.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Material 3 theme built only from tokens (ADR-0010). Dark is designed
/// first; light uses the same structure (docs/design/reference-app.md).
abstract final class AppTheme {
  /// [theme] is the colour theme picked in Settings → Appearance (F-026).
  static ThemeData dark([AppColorTheme theme = AppColorTheme.periwinkle]) =>
      _build(
        Brightness.dark,
        AppThemeTokens.of(theme, Brightness.dark),
        AppThemeTokens.of(theme, Brightness.light),
      );

  static ThemeData light([AppColorTheme theme = AppColorTheme.periwinkle]) =>
      _build(
        Brightness.light,
        AppThemeTokens.of(theme, Brightness.light),
        AppThemeTokens.of(theme, Brightness.dark),
      );

  static ThemeData _build(
    Brightness brightness,
    AppThemeTokens tokens,
    AppThemeTokens inverse,
  ) {
    final c = tokens.colors;
    final violet = tokens.accents.violet;
    final sky = tokens.accents.sky;
    final isDark = brightness == Brightness.dark;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      primaryContainer: c.primaryContainer,
      onPrimaryContainer: c.onPrimaryContainer,
      secondary: violet.accent,
      onSecondary: isDark ? violet.onContainer : c.onPrimary,
      secondaryContainer: violet.container,
      onSecondaryContainer: violet.onContainer,
      tertiary: sky.accent,
      onTertiary: isDark ? sky.onContainer : c.onPrimary,
      tertiaryContainer: sky.container,
      onTertiaryContainer: sky.onContainer,
      error: c.error,
      onError: c.onError,
      errorContainer: c.errorContainer,
      onErrorContainer: c.onErrorContainer,
      surface: c.background,
      onSurface: c.onSurface,
      onSurfaceVariant: c.onSurfaceMuted,
      surfaceContainerLowest: c.background,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surfaceRaised,
      surfaceContainerHighest: c.surfaceHighest,
      outline: c.outline,
      outlineVariant: c.outlineSubtle,
      scrim: c.scrim,
      shadow: c.scrim,
      inverseSurface: inverse.colors.surface,
      onInverseSurface: inverse.colors.onSurface,
      inversePrimary: inverse.colors.primary,
      surfaceTint: Colors.transparent,
    );

    final textTheme = _textTheme(c);
    const stadium = StadiumBorder();
    const buttonText = AppTypography.labelLarge;
    const buttonSize = Size(AppSizes.touchTarget, AppSizes.touchTarget);
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.xl);

    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: AppFonts.base,
      textTheme: textTheme,
      scaffoldBackgroundColor: c.background,
      extensions: [tokens],
      // ISSUE-015: Android reads a tooltip with the phone's voice, not the
      // app's language. Tooltips are visual only; every icon-only button
      // gets its spoken name from its icon's semanticLabel instead.
      tooltipTheme: const TooltipThemeData(excludeFromSemantics: true),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (context) => Icon(
          Icons.adaptive.arrow_back,
          semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
        ),
        closeButtonIconBuilder: (context) => Icon(
          Icons.close,
          semanticLabel: MaterialLocalizations.of(context).closeButtonTooltip,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: stadium,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: stadium,
          textStyle: buttonText,
          side: BorderSide(color: c.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: buttonSize,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          shape: stadium,
          textStyle: buttonText,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceRaised,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: _inputBorder(c.outline),
        enabledBorder: _inputBorder(c.outline),
        focusedBorder: _inputBorder(c.primary, width: AppSizes.outlineSelected),
        errorBorder: _inputBorder(c.error),
        focusedErrorBorder: _inputBorder(
          c.error,
          width: AppSizes.outlineSelected,
        ),
      ),
      // F-026: its own roles, so a colour theme can colour the bar.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.navBar,
        indicatorColor: c.navIndicator,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStatePropertyAll(
          AppTypography.labelMedium.copyWith(color: c.onNavBar),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? c.onNavIndicator
                : c.onNavBar,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surfaceRaised,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.surfaceHighest,
        contentTextStyle: textTheme.bodyMedium,
        actionTextColor: c.primary,
        showCloseIcon: true,
        closeIconColor: c.onSurfaceMuted,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.outlineSubtle, space: 1),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: color, width: width),
      );

  static TextTheme _textTheme(AppColors c) {
    TextStyle on(TextStyle s) => s.copyWith(color: c.onSurface);
    return TextTheme(
      displaySmall: on(AppTypography.displaySmall),
      headlineMedium: on(AppTypography.headlineMedium),
      headlineSmall: on(AppTypography.headlineSmall),
      titleLarge: on(AppTypography.titleLarge),
      titleMedium: on(AppTypography.titleMedium),
      titleSmall: on(AppTypography.titleSmall),
      bodyLarge: on(AppTypography.bodyLarge),
      bodyMedium: on(AppTypography.bodyMedium),
      bodySmall: AppTypography.bodySmall.copyWith(color: c.onSurfaceMuted),
      labelLarge: on(AppTypography.labelLarge),
      labelMedium: on(AppTypography.labelMedium),
      labelSmall: on(AppTypography.labelSmall),
    );
  }
}

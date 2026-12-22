import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/settings/domain/appearance.dart';
import 'package:kinlines/features/settings/presentation/appearance_controller.dart';
import 'package:material_ui/material_ui.dart';

/// "Light", "Dark", "System".
String appearanceModeName(AppLocalizations l10n, AppearanceMode mode) =>
    switch (mode) {
      AppearanceMode.system => l10n.appearance_system,
      AppearanceMode.light => l10n.appearance_light,
      AppearanceMode.dark => l10n.appearance_dark,
    };

/// A colour theme's name (working names, F-026 open question 1).
String colorThemeName(AppLocalizations l10n, AppColorTheme theme) =>
    switch (theme) {
      AppColorTheme.periwinkle => l10n.colorTheme_periwinkle,
      AppColorTheme.sand => l10n.colorTheme_sand,
      AppColorTheme.sky => l10n.colorTheme_sky,
      AppColorTheme.cocoa => l10n.colorTheme_cocoa,
      AppColorTheme.sage => l10n.colorTheme_sage,
      AppColorTheme.rose => l10n.colorTheme_rose,
      AppColorTheme.night => l10n.colorTheme_night,
    };

/// "System · Sand" for the Settings row.
String appearanceLabel(
  AppLocalizations l10n,
  AppearanceMode mode,
  AppColorTheme theme,
) => l10n.appearance_summary(
  appearanceModeName(l10n, mode),
  colorThemeName(l10n, theme),
);

/// Settings → Appearance (F-026). Test id: `screen-appearance`.
class AppearanceScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final mode = ref.watch(currentAppearanceProvider).mode;
    final theme = ref.watch(appColorThemeProvider);
    final controller = ref.read(appearanceControllerProvider.notifier);
    final hintStyle = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.tokens.colors.onSurfaceMuted);
    Widget hint(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Text(text, style: hintStyle),
    );
    Widget header(String text) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: SectionHeader(text),
    );

    return TestId(
      'screen-appearance',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.settings_appearance)),
        body: ListView(
          children: [
            header(l10n.appearance_modeTitle),
            for (final m in AppearanceMode.values)
              TestId(
                'appearance-mode-${m.name}',
                child: ListTile(
                  selected: mode == m,
                  title: Text(appearanceModeName(l10n, m)),
                  // ListTile.selected already tells screen readers.
                  trailing: mode == m ? const Icon(Icons.check_rounded) : null,
                  onTap: mode == m ? null : () => controller.setMode(m),
                ),
              ),
            hint(l10n.appearance_systemHint),
            header(l10n.appearance_colorsTitle),
            for (final t in AppColorTheme.values)
              TestId(
                'color-theme-${t.name}',
                child: ListTile(
                  selected: theme == t,
                  leading: _Swatch(t),
                  title: Text(colorThemeName(l10n, t)),
                  trailing: theme == t ? const Icon(Icons.check_rounded) : null,
                  onTap: theme == t ? null : () => controller.setColorTheme(t),
                ),
              ),
            hint(l10n.appearance_colorsHint),
          ],
        ),
      ),
    );
  }
}

/// A theme's light and dark backgrounds, half each, ringed in its primary.
/// Decorative: the row's title names the theme.
class _Swatch extends StatelessWidget {
  const new(this.theme);

  final AppColorTheme theme;

  @override
  Widget build(BuildContext context) {
    final palette = AppThemePalette.of(theme);
    final brightness = Theme.of(context).brightness;
    final ring = brightness == Brightness.dark
        ? palette.dark.primary
        : palette.light.primary;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: AppSizes.avatarSm,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: ring, width: AppSizes.outlineSelected),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                palette.light.background,
                palette.light.background,
                palette.dark.background,
                palette.dark.background,
              ],
              stops: const [0, 0.5, 0.5, 1],
            ),
          ),
        ),
      ),
    );
  }
}

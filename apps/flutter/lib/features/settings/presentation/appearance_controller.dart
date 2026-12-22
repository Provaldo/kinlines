import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
import 'package:kinlines/features/settings/domain/appearance.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'appearance_controller.g.dart';

/// Settings → Appearance as saved (F-026). Reactive.
@Riverpod(keepAlive: true)
Stream<AppearanceSettings> appearanceSetting(Ref ref) =>
    ref.watch(settingsRepositoryProvider).watchAppearance();

/// The setting as read at start-up (`bootstrap()`), so the first frame is
/// already in the picked theme. Defaults in tests and on a fresh install.
@Riverpod(keepAlive: true)
AppearanceSettings initialAppearance(Ref ref) => defaultAppearance;

/// The appearance the app shows: the saved one, else the start-up value.
@Riverpod(keepAlive: true)
AppearanceSettings currentAppearance(Ref ref) {
  final saved = ref.watch(appearanceSettingProvider);
  return saved.hasValue
      ? saved.requireValue
      : ref.watch(initialAppearanceProvider);
}

/// The colour theme the app shows (an unknown id gives the default).
@Riverpod(keepAlive: true)
AppColorTheme appColorTheme(Ref ref) => colorThemeFrom(
  ref.watch(currentAppearanceProvider).colorTheme,
  AppColorTheme.values,
  AppColorTheme.periwinkle,
);

/// MaterialApp's theme mode (BR-THEME-01: System follows the phone live).
@Riverpod(keepAlive: true)
ThemeMode appThemeMode(Ref ref) =>
    switch (ref.watch(currentAppearanceProvider).mode) {
      AppearanceMode.system => ThemeMode.system,
      AppearanceMode.light => ThemeMode.light,
      AppearanceMode.dark => ThemeMode.dark,
    };

/// Settings → Appearance.
@Riverpod(keepAlive: true)
class AppearanceController extends _$AppearanceController {
  @override
  void build() {}

  Future<void> setMode(AppearanceMode mode) {
    ref.countUsage(UsageKey.settingAppearance); // BR-THEME-03
    return ref.read(settingsRepositoryProvider).saveAppearanceMode(mode);
  }

  Future<void> setColorTheme(AppColorTheme theme) {
    ref.countUsage(UsageKey.settingColorTheme); // BR-THEME-03
    return ref
        .read(settingsRepositoryProvider)
        .saveColorTheme(theme == AppColorTheme.periwinkle ? null : theme.name);
  }
}

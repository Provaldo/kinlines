import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/settings/domain/appearance.dart';
import 'package:kinlines/features/settings/presentation/appearance_controller.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/a11y.dart';
import '../../helpers/fake_settings_repository.dart';
import '../../helpers/fake_usage_repository.dart';
import '../../helpers/pump_circles_app.dart';
import '../../helpers/settle.dart';

/// F-026: Settings → Appearance (light / dark / system and colour themes).
void main() {
  late FakeSettingsRepository settings;
  late FakeUsageRepository usage;

  setUp(() {
    settings = FakeSettingsRepository();
    usage = FakeUsageRepository();
  });

  Future<void> pump(WidgetTester tester, {String? at}) async {
    usePhoneViewport(tester);
    await pumpCirclesApp(
      tester,
      settings: settings,
      usage: usage,
      initialLocation: at ?? RoutePaths.settings,
    );
    await settleAsync(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await settleAsync(tester);
  }

  MaterialApp app(WidgetTester tester) =>
      tester.widget<MaterialApp>(find.byType(MaterialApp));

  /// The primary color the screen is drawn with now.
  Color primary(WidgetTester tester) =>
      Theme.of(tester.element(find.byKey(const Key('screen-appearance'))))
          .colorScheme
          .primary;

  testWidgets('AC1: a fresh install follows the phone with the default '
      'colours', (tester) async {
    await pump(tester);
    await tapKey(tester, 'settings-appearance-info');
    expect(find.text('Now: System · Periwinkle'), findsOneWidget);
    await tapKey(tester, 'settings-appearance-info-close'); // Settings row
    expect(app(tester).themeMode, ThemeMode.system);

    // BR-THEME-01: System follows the phone live.
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpAndSettle();
    final settingsScreen = tester.element(
      find.byKey(const Key('screen-settings')),
    );
    expect(Theme.of(settingsScreen).brightness, Brightness.dark);
  });

  testWidgets('AC2, AC3, AC5: picking Dark and Sand changes the app at once '
      'and counts the changes', (tester) async {
    await pump(tester);
    await tapKey(tester, 'settings-appearance');
    final before = primary(tester);

    await tapKey(tester, 'appearance-mode-dark');
    expect(settings.appearance.mode, AppearanceMode.dark);
    expect(app(tester).themeMode, ThemeMode.dark);

    await tapKey(tester, 'color-theme-sand');
    expect(settings.appearance.colorTheme, 'sand');
    expect(primary(tester), AppThemePalette.sand.dark.primary);
    expect(primary(tester), isNot(before));
    // BR-THEME-02: the status colors don't change with the theme.
    final tokens = Theme.of(
      tester.element(find.byKey(const Key('screen-appearance'))),
    ).extension<AppThemeTokens>()!;
    expect(tokens.status, AppStatusColors.dark);
    expect(tokens.gradient, AppThemePalette.sand.gradient);

    await tapKey(tester, 'appearance-mode-light');
    // Tapping the chosen one again changes and counts nothing.
    await tapKey(tester, 'appearance-mode-light');
    await tapKey(tester, 'color-theme-periwinkle');
    expect(
      settings.appearance,
      defaultAppearance.copyMode(AppearanceMode.light),
    );

    // BR-THEME-03: each change counts once, never the value.
    expect(usage.total(UsageKey.settingAppearance), 2);
    expect(usage.total(UsageKey.settingColorTheme), 2);
  });

  testWidgets('AC2: the start-up value is used before the saved one loads', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final container = ProviderContainer(
      overrides: [
        initialAppearanceProvider.overrideWithValue((
          mode: AppearanceMode.dark,
          colorTheme: 'sky',
        )),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(appThemeModeProvider), ThemeMode.dark);
    expect(container.read(appColorThemeProvider), AppColorTheme.sky);
  });

  testWidgets('AC6: an unknown saved theme gives the default', (tester) async {
    settings.appearance = (mode: AppearanceMode.system, colorTheme: 'lava');
    await pump(tester);
    await tapKey(tester, 'settings-appearance-info');
    expect(find.text('Now: System · Periwinkle'), findsOneWidget);
    await tapKey(tester, 'settings-appearance-info-close');
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final theme in AppColorTheme.values) {
      testWidgets('AC7: Appearance meets the a11y guidelines (${theme.name}, '
          '${mode.name})', (tester) async {
        settings.appearance = (
          mode: mode == ThemeMode.dark
              ? AppearanceMode.dark
              : AppearanceMode.light,
          colorTheme: theme.name,
        );
        await pump(
          tester,
          at: '${RoutePaths.settings}/${RoutePaths.appearance}',
        );
        expect(find.byKey(const Key('screen-appearance')), findsOneWidget);
        await expectMeetsA11yGuidelines(tester);
      });
    }
  }

  testWidgets('AC7: Appearance in Greek at 200% text', (tester) async {
    settings.language = 'el';
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester, at: '${RoutePaths.settings}/${RoutePaths.appearance}');
    expect(find.text('Εμφάνιση'), findsOneWidget);
    expect(find.text('Σύστημα'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

extension on AppearanceSettings {
  AppearanceSettings copyMode(AppearanceMode mode) =>
      (mode: mode, colorTheme: colorTheme);
}

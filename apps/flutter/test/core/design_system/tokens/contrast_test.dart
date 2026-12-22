import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG contrast ratio between two opaque colors.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

const _text = 4.5;
const _ui = 3.0;

void main() {
  // F-026 AC4, BR-THEME-02: every colour theme, light and dark. Status and
  // circle colours are shared, so they're checked on each theme's surfaces.
  for (final theme in AppColorTheme.values) {
    final palette = AppThemePalette.of(theme);
    for (final (mode, c, status, accents) in [
      ('dark', palette.dark, palette.darkStatus, palette.darkAccents),
      ('light', palette.light, palette.lightStatus, palette.lightAccents),
    ]) {
      final name = '${theme.name} $mode';
      _checks(name, c, status, accents, palette.gradient);
    }
  }
}

void _checks(
  String name,
  AppColors c,
  AppStatusColors status,
  AppAccentColors accents,
  LinearGradient gradient,
) {
  group('ADR-0013 contrast ($name)', () {
    void expectRatio(String what, Color fg, Color bg, double min) {
      expect(
        contrast(fg, bg),
        greaterThanOrEqualTo(min),
        reason: '$what in $name theme',
      );
    }

    test('text on every surface', () {
      for (final (surfaceName, surface) in [
        ('background', c.background),
        ('surface', c.surface),
        ('surfaceRaised', c.surfaceRaised),
        ('surfaceHighest', c.surfaceHighest),
      ]) {
        expectRatio('onSurface/$surfaceName', c.onSurface, surface, _text);
        expectRatio(
          'onSurfaceMuted/$surfaceName',
          c.onSurfaceMuted,
          surface,
          _text,
        );
      }
    });

    test('brand pairs', () {
      expectRatio('primary/surface', c.primary, c.surface, _text);
      expectRatio('primary/background', c.primary, c.background, _text);
      expectRatio('onPrimary/primary', c.onPrimary, c.primary, _text);
      expectRatio(
        'onPrimaryContainer/primaryContainer',
        c.onPrimaryContainer,
        c.primaryContainer,
        _text,
      );
      expectRatio(
        'onErrorContainer/errorContainer',
        c.onErrorContainer,
        c.errorContainer,
        _text,
      );
      expectRatio(
        'onSurface/primaryContainer (tab label on its pill)',
        c.onSurface,
        c.primaryContainer,
        _text,
      );
      for (final stop in gradient.colors) {
        expectRatio('onGradient/gradient stop', c.onGradient, stop, _text);
      }
    });

    test('bottom bar (F-026)', () {
      expectRatio('onNavBar/navBar', c.onNavBar, c.navBar, _text);
      expectRatio(
        'onNavIndicator/navIndicator',
        c.onNavIndicator,
        c.navIndicator,
        _text,
      );
      // The pill isn't checked against the bar: the selected tab is also
      // shown by its filled icon (selectedIcon), today's design.
    });

    test('outline is visible on surfaces (UI component 3:1)', () {
      expectRatio('outline/surface', c.outline, c.surface, _ui);
      expectRatio('outline/background', c.outline, c.background, _ui);
      expectRatio('outline/surfaceRaised', c.outline, c.surfaceRaised, _ui);
    });

    test('status colors are readable text on surfaces', () {
      for (final (s, color) in [
        ('onTrack', status.onTrack),
        ('dueSoon', status.dueSoon),
        ('due', status.due),
        ('overdue', status.overdue),
      ]) {
        expectRatio('$s/surface', color, c.surface, _text);
        expectRatio('$s/background', color, c.background, _text);
      }
      expectRatio('error/surface', c.error, c.surface, _text);
      expectRatio('error/background', c.error, c.background, _text);
    });

    test('every circle accent', () {
      for (final hue in AccentHue.values) {
        final a = accents.of(hue);
        expectRatio('${hue.name} accent/surface', a.accent, c.surface, _text);
        expectRatio(
          '${hue.name} accent/background',
          a.accent,
          c.background,
          _text,
        );
        expectRatio(
          '${hue.name} onContainer/container',
          a.onContainer,
          a.container,
          _text,
        );
      }
    });
  });
}

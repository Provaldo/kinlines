/// Settings → Appearance (F-026).
library;

/// Light, dark, or the phone's setting (BR-THEME-01). Stored in `theme_mode`
/// as `light` / `dark`; absent = [system].
enum AppearanceMode {
  system,
  light,
  dark;

  /// The stored value; anything unknown reads as [system].
  static AppearanceMode parse(String? stored) => switch (stored) {
    'light' => light,
    'dark' => dark,
    _ => system,
  };

  /// What is stored, or null for [system] (the key is removed).
  String? get stored => this == system ? null : name;
}

/// The saved appearance: `mode` and the colour theme's id (`color_theme`;
/// null = the default theme). The id is the theme's token key (ADR-0029).
typedef AppearanceSettings = ({AppearanceMode mode, String? colorTheme});

/// Fresh install: the phone's setting and the default colours.
const AppearanceSettings defaultAppearance = (
  mode: AppearanceMode.system,
  colorTheme: null,
);

/// Picks the theme whose id is [stored] from [themes] (their token keys),
/// else [fallback]: a backup from a newer version may hold an id this
/// version doesn't know.
T colorThemeFrom<T extends Enum>(String? stored, List<T> themes, T fallback) {
  for (final t in themes) {
    if (t.name == stored) return t;
  }
  return fallback;
}

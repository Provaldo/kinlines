/// The privacy policy (M9), published from `site/` by GitHub Pages.
final privacyPolicyBase = Uri.https('provaldo.github.io', '/kinlines/');

/// The policy in the app's language: Greek has its own page, every other
/// language gets the English one.
Uri privacyPolicyUri(String languageCode) => privacyPolicyBase.resolve(
  languageCode == 'el' ? 'el/privacy/' : 'privacy/',
);

import 'package:kinlines/core/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

export 'package:kinlines/core/l10n/generated/app_localizations.dart';

/// The delegates every MaterialApp / test / catalog must use.
///
/// Do NOT use `appLocalizationsDelegates`: gen-l10n wires in
/// the legacy `flutter_localizations` Material strings, which `material_ui`
/// widgets can't see, so dialogs and pickers would stay English in Greek
/// (docs/issues/ISSUE-004).
const appLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

extension AppLocalizationsX on BuildContext {
  /// User-facing strings. Always use this instead of literals.
  AppLocalizations get l10n => AppLocalizations.of(this);
}

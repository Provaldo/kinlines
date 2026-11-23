import 'package:circles/core/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

export 'package:circles/core/l10n/generated/app_localizations.dart';

extension AppLocalizationsX on BuildContext {
  /// User-facing strings. Always use this instead of literals.
  AppLocalizations get l10n => AppLocalizations.of(this);
}

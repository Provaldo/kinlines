import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/settings/presentation/language_controller.dart';
import 'package:material_ui/material_ui.dart';

/// A language's own name ("English", "Ελληνικά"), the same in every language
/// so people find theirs.
String languageName(AppLocalizations l10n, String code) => switch (code) {
  'el' => l10n.language_el,
  _ => l10n.language_en,
};

/// The phone's language if Circles has it, else English (what MaterialApp
/// falls back to).
String phoneLanguageCode(BuildContext context) {
  final phone = View.of(context).platformDispatcher.locale.languageCode;
  return AppLocalizations.supportedLocales.any((l) => l.languageCode == phone)
      ? phone
      : 'en';
}

/// "Phone's language (Ελληνικά)" / "English" for the Settings row.
String languageLabel(BuildContext context, String? picked) {
  final l10n = context.l10n;
  return picked == null
      ? l10n.language_system(languageName(l10n, phoneLanguageCode(context)))
      : languageName(l10n, picked);
}

/// Settings → Language (ADR-0014). Test id: `screen-language`.
class LanguageScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final picked = ref.watch(languageSettingProvider).value;
    final controller = ref.read(languageControllerProvider.notifier);
    Widget option(String id, String? code, String title) => TestId(
      id,
      child: ListTile(
        selected: picked == code,
        title: Text(title),
        // ListTile.selected already tells screen readers.
        trailing: picked == code ? const Icon(Icons.check_rounded) : null,
        onTap: () => controller.set(code),
      ),
    );

    return TestId(
      'screen-language',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.settings_language)),
        body: ListView(
          children: [
            option('language-system', null, languageLabel(context, null)),
            for (final locale in AppLocalizations.supportedLocales)
              option(
                'language-${locale.languageCode}',
                locale.languageCode,
                languageName(l10n, locale.languageCode),
              ),
          ],
        ),
      ),
    );
  }
}

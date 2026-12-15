import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/backup/domain/backup_rules.dart';

/// ADR-0014: every translation has exactly the template's keys and keeps its
/// placeholders. CI runs this, so a missing or stray key fails the build.
void main() {
  Map<String, dynamic> arb(String locale) =>
      jsonDecode(File('../../shared/i18n/app_$locale.arb').readAsStringSync())
          as Map<String, dynamic>;

  final en = arb('en');
  final keys = en.keys.where((k) => !k.startsWith('@')).toSet();
  final translations = [
    for (final l in AppLocalizations.supportedLocales)
      if (l.languageCode != 'en') l.languageCode,
  ];

  test('Greek is supported', () => expect(translations, contains('el')));

  for (final locale in translations) {
    group('app_$locale.arb', () {
      final other = arb(locale);

      test('has exactly the template keys', () {
        final otherKeys = other.keys.where((k) => !k.startsWith('@')).toSet();
        expect(keys.difference(otherKeys), isEmpty, reason: 'missing');
        expect(otherKeys.difference(keys), isEmpty, reason: 'not in template');
      });

      test('keeps every placeholder', () {
        for (final key in keys) {
          final meta = en['@$key'] as Map<String, dynamic>?;
          final names =
              (meta?['placeholders'] as Map<String, dynamic>?)?.keys ??
              const <String>[];
          for (final name in names) {
            expect(
              (other[key] as String).contains('{$name'),
              isTrue,
              reason: '$key lost {$name}',
            );
          }
        }
      });
    });
  }

  test('BR-BACKUP-04 Greek confirmation words are typeable as shown', () {
    final el = lookupAppLocalizations(const Locale('el'));
    expect(el.replace_word, 'ΑΝΤΙΚΑΤΑΣΤΑΣΗ');
    expect(el.deleteAll_word, 'ΔΙΑΓΡΑΦΗ');
    // Lower case and without accents still matches.
    expect(confirmationMatches('αντικατασταση', el.replace_word), isTrue);
    expect(confirmationMatches('διαγραφή', el.deleteAll_word), isTrue);
  });
}

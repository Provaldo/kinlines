import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/utils/text_normalize.dart';

void main() {
  group('normalizeText (BR-CIRCLE-03, BR-PERSON-03/04)', () {
    test('trims, collapses inner whitespace and lowercases', () {
      expect(normalizeText('  Close   Friends '), 'close friends');
    });

    test('removes Latin accents', () {
      expect(
        normalizeText('Ádám Çelik Ñoño Øre Straße'),
        'adam celik nono ore strasse',
      );
    });

    test('removes Greek accents and diaeresis', () {
      expect(
        normalizeText('Ελένη Άλκηστη Ϊάσων ΰ ΐ'),
        'ελενη αλκηστη ιασων υ ι',
      );
    });

    test('folds Greek final sigma so search matches either form', () {
      expect(normalizeText('Νίκος'), 'νικοσ');
      expect(normalizeText('ΝΙΚΟΣ'), 'νικοσ');
    });

    test('keeps emoji and other scripts intact', () {
      expect(normalizeText('Ada 👩‍🚀'), 'ada 👩‍🚀');
    });
  });
}

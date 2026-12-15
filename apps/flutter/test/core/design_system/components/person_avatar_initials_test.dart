import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/design_system/components/person_avatar.dart';

void main() {
  group('initialsOf', () {
    test('first letters of first and last word', () {
      expect(initialsOf('Maria Papadopoulou'), 'MP');
      expect(initialsOf('Anna Maria Lopez'), 'AL');
    });
    test(
      'single word gives one letter',
      () => expect(initialsOf('Nikos'), 'N'),
    );
    test('trims and collapses whitespace', () {
      expect(initialsOf('  jo   smith  '), 'JS');
    });
    test('empty name gives empty initials', () => expect(initialsOf('  '), ''));
    test('Greek letters with accents', () {
      expect(initialsOf('Ελένη Άλκηστη'), 'ΕΆ');
    });
    test('keeps emoji graphemes intact', () {
      expect(initialsOf('👩‍🚀 Ada'), '👩‍🚀A');
    });
  });
}

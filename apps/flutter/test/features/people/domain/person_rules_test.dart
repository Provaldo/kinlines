import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';

final _t0 = DateTime.utc(2026);
var _seq = 0;

Person _p(
  String first, {
  String? last,
  String? nick,
  bool fav = false,
  DateTime? created,
}) => Person(
  id: 'p${_seq++}',
  circleId: 'c',
  firstName: first,
  lastName: last,
  displayName: nick,
  isFavorite: fav,
  createdAt: created ?? _t0,
);

void main() {
  group('BR-PERSON-01 validation', () {
    test('first name is required (empty or spaces rejected)', () {
      for (final first in ['', '   ']) {
        expect(
          validatePerson(PersonDraft(firstName: first, circleId: 'c')),
          const PersonValidation.invalid({
            PersonField.firstName: PersonError.required,
          }),
          reason: '"$first"',
        );
      }
    });

    test('a circle is required', () {
      expect(
        validatePerson(const PersonDraft(firstName: 'Ann', circleId: '')),
        const PersonValidation.invalid({
          PersonField.circle: PersonError.required,
        }),
      );
    });

    test('fields are trimmed and empty optionals become null', () {
      final result = validatePerson(
        const PersonDraft(
          firstName: '  Eleni ',
          lastName: '  ',
          displayName: ' Lena ',
          notes: '\n  Likes jazz.  \n',
          circleId: 'c',
        ),
      );
      expect(
        result,
        const PersonValidation.valid(
          PersonDraft(
            firstName: 'Eleni',
            displayName: 'Lena',
            notes: 'Likes jazz.',
            circleId: 'c',
          ),
        ),
      );
    });

    test('names longer than the maximum are rejected', () {
      expect(
        validatePerson(
          PersonDraft(firstName: 'x' * (maxNameLength + 1), circleId: 'c'),
        ),
        const PersonValidation.invalid({
          PersonField.firstName: PersonError.tooLong,
        }),
      );
    });
  });

  group('BR-PERSON-02 display label', () {
    test('nickname wins', () {
      expect(displayLabel(_p('Eleni', last: 'Papa', nick: 'Lena')), 'Lena');
    });
    test('otherwise first + last', () {
      expect(displayLabel(_p('Eleni', last: 'Papa')), 'Eleni Papa');
    });
    test('or first only', () => expect(displayLabel(_p('Eleni')), 'Eleni'));
  });

  group('BR-PERSON-03 sorting', () {
    test('ignores case and accents; Latin before Greek', () {
      final sorted = sortPeople([
        _p('Zoe'),
        _p('Ελένη'),
        _p('ana'),
        _p('Ádám'),
      ]);
      expect(sorted.map(displayLabel), ['Ádám', 'ana', 'Zoe', 'Ελένη']);
    });

    test('ties break by last name, then creation time', () {
      final a = _p('Maria', last: 'Zeta', created: _t0);
      final b = _p('Maria', last: 'Alpha', created: _t0);
      final c1 = _p('Nick', created: _t0.add(const Duration(days: 1)));
      final c0 = _p('Nick', created: _t0);
      final sorted = sortPeople([a, c1, b, c0]);
      expect(sorted, [b, a, c0, c1]);
    });

    test('BR-PERSON-07 favorites come first, sorted among themselves', () {
      final z = _p('Zoe', fav: true);
      final a = _p('Ann');
      final b = _p('Bea', fav: true);
      expect(sortPeople([z, a, b]), [b, z, a]);
    });
  });

  group('BR-PERSON-04 search', () {
    final eleni = _p('Ελένη', last: 'Παππά', nick: 'Lena');

    test('matches the start of any name word, ignoring case and accents', () {
      expect(matchesSearch(eleni, 'ελενη'), isTrue);
      expect(matchesSearch(eleni, 'ΕΛΕΝΗ'), isTrue);
      expect(matchesSearch(eleni, 'παπ'), isTrue);
      expect(matchesSearch(eleni, 'len'), isTrue); // nickname
      expect(matchesSearch(eleni, 'pap'), isFalse); // Latin ≠ Greek
      expect(matchesSearch(eleni, 'λενη'), isFalse); // not a word start
    });

    test('every query word must match', () {
      expect(matchesSearch(eleni, 'ελ παπ'), isTrue);
      expect(matchesSearch(eleni, 'ελ zzz'), isFalse);
    });

    test('an empty query matches everyone', () {
      expect(matchesSearch(eleni, '   '), isTrue);
    });

    test('search key holds the normalized name words', () {
      expect(searchKeyOf(eleni), 'ελενη παππα lena');
    });
  });

  group('BR-PERSON-08 filter counts', () {
    test('counts per filter; archived people only under Archived', () {
      final counts = countPeopleByFilter([
        _p('Ann', fav: true),
        _p('Bob').copyWith(circleId: 'friends'),
        _p('Cy').copyWith(circleId: 'friends'),
        _p('Dee', fav: true).copyWith(circleId: 'friends', archivedAt: _t0),
      ]);
      expect(counts, {
        const PeopleFilter.all(): 3,
        const PeopleFilter.favorites(): 1,
        const PeopleFilter.circle('c'): 1,
        const PeopleFilter.circle('friends'): 2,
        const PeopleFilter.archived(): 1,
      });
    });

    test('no people, no counts (a missing filter means 0)', () {
      expect(countPeopleByFilter(const []), isEmpty);
    });
  });

  group('BR-PERSON-09 A–Z bar letters', () {
    test('first letter, uppercase, accents removed; # for symbols and '
        'digits', () {
      expect(indexLetter(_p('anna')), 'A');
      expect(indexLetter(_p('Ήρα')), 'Η');
      expect(indexLetter(_p('Élodie')), 'E');
      expect(indexLetter(_p('ςigma')), 'Σ');
      expect(indexLetter(_p("'Αλέξανδρος")), '#');
      expect(indexLetter(_p('7up')), '#');
      expect(indexLetter(_p('Eleni', nick: 'Lena')), 'L'); // display label
    });

    test('each letter once, at its first row, in list order', () {
      final people = sortPeople([
        _p('Bob'),
        _p('Ann'),
        _p('Άννα'),
        _p('Alex'),
        _p('#1'),
        _p('Βασίλης'),
      ]);
      expect(letterStarts(people), {'#': 0, 'A': 1, 'B': 3, 'Α': 4, 'Β': 5});
    });
  });
}

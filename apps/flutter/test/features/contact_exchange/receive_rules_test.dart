import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_exchange/domain/receive_rules.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/facts/domain/fact.dart';

ContactMethod _m(String personId, ContactKind kind, String value) =>
    ContactMethod(
      id: '$personId-$value',
      personId: personId,
      kind: kind,
      value: value,
    );

void main() {
  const card = SharedCard(
    firstName: 'Ann',
    lastName: 'Lee',
    title: 'Engineer',
    company: 'Acme',
    note: 'Flutter',
    methods: [
      ContactMethodDraft(kind: ContactKind.phone, value: '691 234 5678'),
      ContactMethodDraft(kind: ContactKind.email, value: 'Ann@Example.com'),
    ],
  );

  group('BR-CARD-03 matchPerson', () {
    test('same number in another format → that person', () {
      final living = [
        _m('bob', ContactKind.phone, '+30 699 000 0000'),
        _m('ann', ContactKind.phone, '+30 691 234 5678'),
      ];
      expect(matchPerson(card, living, region: 'GR'), 'ann');
    });

    test('same email, any case → that person', () {
      final living = [_m('ann2', ContactKind.email, 'ann@example.com')];
      expect(matchPerson(card, living, region: 'GR'), 'ann2');
    });

    test('nothing in common → null; app handles do not count', () {
      final living = [
        _m('x', ContactKind.whatsapp, '+306912345678'),
        _m('y', ContactKind.email, 'other@example.com'),
      ];
      expect(matchPerson(card, living, region: 'GR'), isNull);
    });
  });

  group('BR-CARD-03/04 receivedPerson', () {
    test('person with met at / on, cleaned methods and an occupation fact', () {
      final r = receivedPerson(
        card,
        circleId: 'business',
        metWhere: '  Web Summit ',
        metOn: DateTime.utc(2026, 11, 24),
      );
      expect(r.person.firstName, 'Ann');
      expect(r.person.lastName, 'Lee');
      expect(r.person.circleId, 'business');
      expect(r.person.metWhere, 'Web Summit');
      expect(r.person.metOn, DateTime.utc(2026, 11, 24));
      expect(r.methods.map((m) => (m.kind, m.isPrimary)), [
        (ContactKind.phone, true),
        (ContactKind.email, true),
      ]);
      expect(
        r.occupation,
        const FactDraft(type: FactType.occupation, body: 'Engineer · Acme'),
      );
    });

    test('no title or company → no fact; the note is not stored', () {
      final r = receivedPerson(
        const SharedCard(firstName: 'Bo', note: 'hi'),
        circleId: 'c',
        metOn: DateTime.utc(2026),
      );
      expect(r.occupation, isNull);
      expect(r.person.notes, isNull);
      expect(r.person.metWhere, isNull);
    });

    test('names longer than allowed are cut', () {
      final r = receivedPerson(
        SharedCard(firstName: 'A' * 200),
        circleId: 'c',
        metOn: DateTime.utc(2026),
      );
      expect(r.person.firstName.length, 80);
    });
  });
}

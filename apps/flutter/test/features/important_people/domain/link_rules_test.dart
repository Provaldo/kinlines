import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/important_people/domain/link_rules.dart';
import 'package:kinlines/features/important_people/domain/person_link.dart';

PersonLink _link(
  String from,
  Relation r, {
  String? to,
  String? name,
  String id = 'l',
}) => PersonLink(
  id: id,
  personId: from,
  relation: r,
  relatedPersonId: to,
  name: name,
);

void main() {
  group('BR-LINK-02 reverse relations', () {
    test('pairs', () {
      expect(Relation.parent.reverse, Relation.child);
      expect(Relation.child.reverse, Relation.parent);
      expect(Relation.boss.reverse, Relation.employee);
      expect(Relation.employee.reverse, Relation.boss);
      for (final r in [
        Relation.partner,
        Relation.sibling,
        Relation.friend,
        Relation.colleague,
        Relation.other,
      ]) {
        expect(r.reverse, r);
      }
    });

    test('a profile sees its own links and reversed links pointing at it', () {
      final links = [
        _link('eleni', Relation.sibling, to: 'maria', id: 'a'),
        _link('nikos', Relation.boss, to: 'anna', id: 'b'),
        _link('anna', Relation.pet, name: 'Luna', id: 'c'),
        _link('zoe', Relation.friend, to: 'nikos', id: 'd'),
      ];

      expect(entriesFor('maria', links), [
        const ImportantPersonEntry(
          linkId: 'a',
          relation: Relation.sibling,
          relatedPersonId: 'eleni',
          isReverse: true,
        ),
      ]);
      expect(entriesFor('anna', links), [
        const ImportantPersonEntry(
          linkId: 'b',
          relation: Relation.employee,
          relatedPersonId: 'nikos',
          isReverse: true,
        ),
        const ImportantPersonEntry(
          linkId: 'c',
          relation: Relation.pet,
          name: 'Luna',
        ),
      ]);
    });
  });

  group('BR-LINK-01/03 validation', () {
    final existing = [
      _link('eleni', Relation.sibling, to: 'maria', id: 'a'),
      _link('nikos', Relation.boss, to: 'anna', id: 'b'),
    ];

    LinkValidation check(String owner, LinkDraft d, {String? editingId}) =>
        validateLink(owner, d, existing, editingId: editingId);

    test('needs exactly one target: a person or a name', () {
      expect(
        check('eleni', const LinkDraft(relation: Relation.friend)),
        const LinkValidation.invalid(LinkError.targetRequired),
      );
      expect(
        check('eleni', const LinkDraft(relation: Relation.friend, name: '  ')),
        const LinkValidation.invalid(LinkError.targetRequired),
      );
      expect(
        check(
          'eleni',
          const LinkDraft(relation: Relation.friend, name: ' Marco '),
        ),
        const LinkValidation.valid(
          LinkDraft(relation: Relation.friend, name: 'Marco'),
        ),
      );
    });

    test('cannot link to yourself', () {
      expect(
        check(
          'eleni',
          const LinkDraft(relation: Relation.friend, relatedPersonId: 'eleni'),
        ),
        const LinkValidation.invalid(LinkError.self),
      );
    });

    test('pet is free-text only', () {
      expect(
        check(
          'eleni',
          const LinkDraft(relation: Relation.pet, relatedPersonId: 'maria'),
        ),
        const LinkValidation.invalid(LinkError.petNeedsName),
      );
    });

    test('same pair + relation is a duplicate in either direction', () {
      expect(
        check(
          'maria',
          const LinkDraft(relation: Relation.sibling, relatedPersonId: 'eleni'),
        ),
        const LinkValidation.invalid(LinkError.duplicate),
      );
      expect(
        check(
          'anna',
          const LinkDraft(
            relation: Relation.employee,
            relatedPersonId: 'nikos',
          ),
        ),
        const LinkValidation.invalid(LinkError.duplicate),
      );
      expect(
        check(
          'maria',
          const LinkDraft(relation: Relation.friend, relatedPersonId: 'eleni'),
        ),
        isA<LinkValid>(),
      );
    });

    test('editing a link is not a duplicate of itself', () {
      expect(
        check(
          'eleni',
          const LinkDraft(relation: Relation.sibling, relatedPersonId: 'maria'),
          editingId: 'a',
        ),
        isA<LinkValid>(),
      );
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/contact_exchange/data/vcard_codec.dart';
import 'package:kinlines/features/contact_exchange/domain/card_rules.dart';
import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/people/domain/person.dart';

ContactMethodDraft _d(
  ContactKind kind,
  String value, {
  String? label,
  bool primary = false,
}) => ContactMethodDraft(
  kind: kind,
  value: value,
  label: label,
  isPrimary: primary,
);

void main() {
  const codec = VCardCodec();

  group('VCardCodec (ADR-0019)', () {
    const card = SharedCard(
      firstName: 'Μαρία',
      lastName: 'Παπαδοπούλου',
      title: 'Engineer',
      company: 'Acme',
      note: 'Flutter & coffee',
      methods: [
        ContactMethodDraft(
          kind: ContactKind.phone,
          value: '+30 691 234 5678',
          label: 'mobile',
          isPrimary: true,
        ),
        ContactMethodDraft(
          kind: ContactKind.phone,
          value: '210 000 0000',
          label: 'work',
        ),
        ContactMethodDraft(
          kind: ContactKind.email,
          value: 'maria@example.com',
          label: 'work',
          isPrimary: true,
        ),
        ContactMethodDraft(kind: ContactKind.whatsapp, value: '+306912345678'),
        ContactMethodDraft(kind: ContactKind.telegram, value: 'maria_p'),
        ContactMethodDraft(kind: ContactKind.instagram, value: 'maria.p'),
        ContactMethodDraft(kind: ContactKind.linkedin, value: 'maria-p'),
        ContactMethodDraft(kind: ContactKind.facebook, value: 'maria.p'),
        ContactMethodDraft(
          kind: ContactKind.other,
          value: 'https://maria.example.com',
          label: 'Blog',
        ),
      ],
    );

    test('vCard 3.0 with the name, organisation and every method', () {
      final text = codec.encode(card);
      expect(text, startsWith('BEGIN:VCARD'));
      expect(text, contains('VERSION:3.0'));
      expect(text, contains('Παπαδοπούλου'));
      expect(text, contains('Acme'));
    });

    test('round trip keeps every field and kind', () {
      final back = codec.decode(codec.encode(card)).single;
      expect(back.firstName, 'Μαρία');
      expect(back.lastName, 'Παπαδοπούλου');
      expect(back.title, 'Engineer');
      expect(back.company, 'Acme');
      expect(back.note, 'Flutter & coffee');
      expect(
        back.methods.map((m) => (m.kind, m.value, m.label)),
        unorderedEquals([
          (ContactKind.phone, '+30 691 234 5678', 'mobile'),
          (ContactKind.phone, '210 000 0000', 'work'),
          (ContactKind.email, 'maria@example.com', 'work'),
          (ContactKind.whatsapp, '+306912345678', null),
          (ContactKind.telegram, 'maria_p', null),
          (ContactKind.instagram, 'maria.p', null),
          (ContactKind.linkedin, 'maria-p', null),
          (ContactKind.facebook, 'maria.p', null),
          (ContactKind.other, 'https://maria.example.com', 'Blog'),
        ]),
      );
    });

    test('reads a plain vCard from another app; garbage → nothing', () {
      const fromPhone =
          'BEGIN:VCARD\r\nVERSION:3.0\r\nN:Smith;John;;;\r\nFN:John Smith\r\n'
          'TEL;TYPE=CELL:+44 7700 900123\r\nEND:VCARD\r\n';
      final c = codec.decode(fromPhone).single;
      expect(c.fullName, 'John Smith');
      expect(c.methods.single.value, '+44 7700 900123');
      expect(codec.decode('hello'), isEmpty);
    });

    test('a birthday, with or without the year (F-023 export)', () {
      final withYear = codec.encode(
        card.copyWith(birthday: StoredDate.parse('1990-03-14')),
      );
      expect(withYear, contains('BDAY:1990-03-14'));
      final noYear = codec.encode(
        card.copyWith(birthday: StoredDate.parse('--03-14')),
      );
      expect(noYear, contains('BDAY:--03-14'));
      expect(codec.encode(card), isNot(contains('BDAY')));
    });

    test('several cards in one file', () {
      final two =
          codec.encode(card) + codec.encode(card.copyWith(firstName: 'Ann'));
      expect(codec.decode(two).map((c) => c.firstName), ['Μαρία', 'Ann']);
    });
  });

  group('BR-CARD-01 what is shared', () {
    test('my card: number apps on the mobile get the number they use', () {
      final shared = sharedFromMyCard(
        MyCard(
          id: '1',
          label: 'Work',
          firstName: 'Ann',
          sortOrder: 0,
          methods: [
            _d(ContactKind.phone, '691', label: 'mobile', primary: true),
            _d(ContactKind.whatsapp, ''),
            _d(ContactKind.signal, ''),
          ],
        ),
      );
      expect(shared.methods.map((m) => (m.kind, m.value)), [
        (ContactKind.phone, '691'),
        (ContactKind.whatsapp, '691'),
        (ContactKind.signal, '691'),
      ]);
    });

    test('a person: name and only the picked methods', () {
      final ann = Person(
        id: 'p',
        circleId: 'c',
        firstName: 'Ann',
        lastName: 'Lee',
        notes: 'secret',
        createdAt: DateTime.utc(2026),
      );
      final shared = sharedFromPerson(ann, [
        const ContactMethod(
          id: 'm',
          personId: 'p',
          kind: ContactKind.email,
          value: 'ann@example.com',
        ),
      ]);
      expect(shared.fullName, 'Ann Lee');
      expect(shared.note, isNull);
      expect(shared.title, isNull);
      expect(shared.methods.single.value, 'ann@example.com');
    });
  });

  group('validateCard / cleanCard', () {
    test('label and first name are required; lengths limited', () {
      expect(validateCard(const MyCardDraft(label: ' ', firstName: '')), {
        CardField.label: CardError.required,
        CardField.firstName: CardError.required,
      });
      expect(
        validateCard(
          MyCardDraft(label: 'Work', firstName: 'Ann', note: 'x' * 141),
        ),
        {CardField.note: CardError.tooLong},
      );
      expect(
        validateCard(const MyCardDraft(label: 'Work', firstName: 'Ann')),
        isEmpty,
      );
    });

    test('cleanCard trims and nulls empty fields; methods cleaned', () {
      final c = cleanCard(
        MyCardDraft(
          label: ' Work ',
          firstName: ' Ann ',
          title: '  ',
          methods: [_d(ContactKind.phone, ' 691 ', label: 'mobile')],
        ),
      );
      expect(c.label, 'Work');
      expect(c.firstName, 'Ann');
      expect(c.title, isNull);
      expect(c.methods.single.value, '691');
      expect(c.methods.single.isPrimary, isTrue);
    });

    test('methods JSON round trip', () {
      final methods = [
        _d(ContactKind.phone, '691', label: 'mobile', primary: true),
        _d(ContactKind.other, 'x.com', label: 'Site'),
      ];
      expect(decodeCardMethods(encodeCardMethods(methods)), methods);
    });
  });
}

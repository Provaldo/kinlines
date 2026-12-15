import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/platform/contacts_source.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contacts_import/domain/import_rules.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';

void main() {
  const maria = PhoneContact(
    id: '5',
    displayName: 'Maria Papadopoulou',
    firstName: 'Maria',
    lastName: 'Papadopoulou',
    nickname: 'Mary',
    numbers: [
      PhoneNumber('6912345678', label: PhoneLabel.mobile),
      // Same number again, from the WhatsApp raw contact (ADR-0016 spike).
      PhoneNumber('+306912345678', label: PhoneLabel.mobile),
      PhoneNumber('210 123 4567', label: PhoneLabel.home),
    ],
    emails: [
      PhoneEmail('maria@example.com', label: PhoneLabel.home),
      PhoneEmail('Maria@Example.com', label: PhoneLabel.work),
      PhoneEmail('maria@work.gr', label: PhoneLabel.work),
    ],
    apps: {
      PhoneApp.whatsapp: '+306912345678',
      PhoneApp.viber: '+306999999999',
      PhoneApp.telegram: null,
    },
    birthday: (month: 3, day: 14, year: 1990),
  );

  group('BR-CONTACT-01 mapPhoneContact', () {
    final mapped = mapPhoneContact(maria, circleId: 'friends', region: 'GR');

    test('copies names; the nickname becomes the display name', () {
      expect(mapped.person.firstName, 'Maria');
      expect(mapped.person.lastName, 'Papadopoulou');
      expect(mapped.person.displayName, 'Mary');
      expect(mapped.person.circleId, 'friends');
    });

    test('numbers once per E.164 (BR-CONTACT-04), as entered, labelled; '
        'the first is primary', () {
      final phones = mapped.methods.where((m) => m.kind == ContactKind.phone);
      expect(phones.map((m) => (m.value, m.label, m.isPrimary)), [
        ('6912345678', 'mobile', true),
        ('210 123 4567', 'home', false),
      ]);
    });

    test('emails once (case-insensitive), labelled', () {
      final emails = mapped.methods.where((m) => m.kind == ContactKind.email);
      expect(emails.map((m) => (m.value, m.label, m.isPrimary)), [
        ('maria@example.com', 'home', true),
        ('maria@work.gr', 'work', false),
      ]);
    });

    test('apps: on the mobile number → empty value; another number → that '
        'number; unknown number → empty', () {
      final apps = {
        for (final m in mapped.methods.where((m) => m.kind.isApp))
          m.kind: m.value,
      };
      expect(apps, {
        ContactKind.whatsapp: '',
        ContactKind.viber: '+306999999999',
        ContactKind.telegram: '',
      });
    });

    test('birthday becomes a stored date (year optional)', () {
      expect(mapped.birthday, const StoredDate(3, 14, year: 1990));
      final noYear = mapPhoneContact(
        const PhoneContact(
          id: '1',
          displayName: 'A',
          birthday: (month: 2, day: 29, year: null),
        ),
        circleId: 'c',
      );
      expect(noYear.birthday, const StoredDate(2, 29));
      final invalid = mapPhoneContact(
        const PhoneContact(
          id: '1',
          displayName: 'A',
          birthday: (month: 2, day: 30, year: 2001),
        ),
        circleId: 'c',
      );
      expect(invalid.birthday, isNull);
    });

    test('no first name: the display name is used; long names are cut', () {
      final company = mapPhoneContact(
        PhoneContact(id: '2', displayName: 'Acme ${'x' * 200}'),
        circleId: 'c',
      );
      expect(company.person.firstName, startsWith('Acme'));
      expect(company.person.firstName.length, lessThanOrEqualTo(100));
      expect(company.person.lastName, isNull);
    });

    test('without a region, duplicates are matched by digits only', () {
      final m = mapPhoneContact(maria, circleId: 'c');
      expect(m.methods.where((x) => x.kind == ContactKind.phone), hasLength(3));
    });
  });

  group('BR-CONTACT-03 newMethodsFromPhone', () {
    ContactMethod existing(
      ContactKind kind,
      String value, {
      String? label,
      bool primary = false,
    }) => ContactMethod(
      id: '$kind$value',
      personId: 'p',
      kind: kind,
      value: value,
      label: label,
      isPrimary: primary,
    );

    final incoming = mapPhoneContact(maria, circleId: 'c', region: 'GR');

    test('adds only numbers, emails and apps that are not there yet', () {
      final added = newMethodsFromPhone(
        existing: [
          existing(
            ContactKind.phone,
            '+30 691 234 5678',
            label: 'work',
            primary: true,
          ),
          existing(ContactKind.email, 'MARIA@example.com', primary: true),
          existing(ContactKind.whatsapp, '+30 600'),
        ],
        incoming: incoming.methods,
        region: 'GR',
      );
      expect(added.map((m) => (m.kind, m.value, m.isPrimary)), [
        (ContactKind.phone, '210 123 4567', false),
        (ContactKind.email, 'maria@work.gr', false),
        (ContactKind.viber, '+306999999999', false),
        (ContactKind.telegram, '', false),
      ]);
    });

    test('the first new phone / email is primary only when the person has '
        'none of that kind', () {
      final added = newMethodsFromPhone(
        existing: [existing(ContactKind.instagram, 'maria')],
        incoming: incoming.methods,
        region: 'GR',
      );
      expect(
        added
            .where((m) => m.kind.hasPrimary)
            .map((m) => (m.value, m.isPrimary)),
        [
          ('6912345678', true),
          ('210 123 4567', false),
          ('maria@example.com', true),
          ('maria@work.gr', false),
        ],
      );
    });

    test('nothing new → nothing added', () {
      final all = [
        for (final (i, d) in incoming.methods.indexed)
          ContactMethod(
            id: '$i',
            personId: 'p',
            kind: d.kind,
            value: d.value,
            label: d.label,
            isPrimary: d.isPrimary,
          ),
      ];
      expect(
        newMethodsFromPhone(
          existing: all,
          incoming: incoming.methods,
          region: 'GR',
        ),
        isEmpty,
      );
    });
  });
}

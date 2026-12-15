import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method_rules.dart';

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

ContactMethod _m(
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

void main() {
  group('BR-CONTACT-04 toE164', () {
    test('adds the region code to a national number (AC7)', () {
      expect(toE164('69 1234 5678', region: 'GR'), '+306912345678');
      expect(toE164('6912345678', region: 'gr'), '+306912345678');
    });

    test('keeps a number with a country code, whatever the region', () {
      expect(toE164('+30 691 234 5678', region: 'DE'), '+306912345678');
      expect(toE164('+44 (0)20 7946 0018'), '+442079460018');
      expect(toE164('0030 6912345678', region: 'US'), '+306912345678');
      expect(toE164('011 30 6912345678', region: 'US'), '+306912345678');
    });

    test('drops the trunk prefix where the region has one', () {
      expect(toE164('020 7946 0018', region: 'GB'), '+442079460018');
      expect(toE164('0151 12345678', region: 'DE'), '+4915112345678');
      expect(toE164('8 916 123-45-67', region: 'RU'), '+79161234567');
      expect(toE164('(212) 555-0100', region: 'US'), '+12125550100');
      expect(toE164('1 212 555 0100', region: 'US'), '+12125550100');
    });

    test('keeps the leading 0 where it is part of the number (Italy)', () {
      expect(toE164('06 1234 5678', region: 'IT'), '+390612345678');
    });

    test('null without a known region, or when it is not a number', () {
      expect(toE164('6912345678'), isNull);
      expect(toE164('6912345678', region: 'ZZ'), isNull);
      expect(toE164('hello', region: 'GR'), isNull);
      expect(toE164('12', region: 'GR'), isNull);
      expect(toE164('+1234567890123456'), isNull);
    });

    test('phoneKey compares by E.164, else by digits', () {
      expect(
        phoneKey('6912345678', region: 'GR'),
        phoneKey('+306912345678', region: 'GR'),
      );
      expect(phoneKey('691-234'), '691234');
    });
  });

  group('validateContactMethod', () {
    test('phones need digits and only phone characters', () {
      expect(validateContactMethod(_d(ContactKind.phone, '')), isNotNull);
      expect(validateContactMethod(_d(ContactKind.phone, 'abc')), isNotNull);
      expect(
        validateContactMethod(_d(ContactKind.phone, '+30 (691) 234-5678')),
        isNull,
      );
    });

    test('emails need a plausible address', () {
      expect(
        validateContactMethod(_d(ContactKind.email, 'ann@example')),
        ContactMethodError.invalidEmail,
      );
      expect(validateContactMethod(_d(ContactKind.email, 'a@b.gr')), isNull);
    });

    test('number apps may be empty (= primary mobile) or hold a number', () {
      expect(validateContactMethod(_d(ContactKind.whatsapp, '')), isNull);
      expect(
        validateContactMethod(_d(ContactKind.viber, '+30 691 234 5678')),
        isNull,
      );
      expect(
        validateContactMethod(_d(ContactKind.signal, 'not a number')),
        ContactMethodError.invalidPhone,
      );
    });

    test('Telegram takes a number or a username', () {
      expect(validateContactMethod(_d(ContactKind.telegram, '@ann_k')), isNull);
      expect(validateContactMethod(_d(ContactKind.telegram, 'ann_k')), isNull);
      expect(
        validateContactMethod(_d(ContactKind.telegram, '+306912345678')),
        isNull,
      );
      expect(
        validateContactMethod(_d(ContactKind.telegram, 'a b')),
        ContactMethodError.invalidHandle,
      );
    });

    test('handles are required; Other also needs a label', () {
      expect(
        validateContactMethod(_d(ContactKind.instagram, ' ')),
        ContactMethodError.required,
      );
      expect(
        validateContactMethod(_d(ContactKind.instagram, '@ann.k')),
        isNull,
      );
      expect(
        validateContactMethod(_d(ContactKind.other, 'ann.example.com')),
        ContactMethodError.labelRequired,
      );
      expect(
        validateContactMethod(
          _d(ContactKind.other, 'ann.example.com', label: 'Blog'),
        ),
        isNull,
      );
    });

    test('limits value and label length', () {
      expect(
        validateContactMethod(_d(ContactKind.linkedin, 'x' * 201)),
        ContactMethodError.tooLong,
      );
      expect(
        validateContactMethod(
          _d(ContactKind.other, 'x', label: 'y' * (maxMethodLabelLength + 1)),
        ),
        ContactMethodError.tooLong,
      );
    });
  });

  group('cleanMethods', () {
    test('trims values and labels; drops labels of handle kinds', () {
      final out = cleanMethods([
        _d(ContactKind.phone, '  691 ', label: 'mobile'),
        _d(ContactKind.instagram, ' @ann ', label: 'x'),
        _d(ContactKind.other, ' site ', label: ' Blog '),
      ]);
      expect(out.map((m) => m.value), ['691', '@ann', 'site']);
      expect(out.map((m) => m.label), ['mobile', null, 'Blog']);
    });

    test('one primary per phone / email: the first marked, else the first', () {
      final out = cleanMethods([
        _d(ContactKind.phone, '1'),
        _d(ContactKind.phone, '2', primary: true),
        _d(ContactKind.phone, '3', primary: true),
        _d(ContactKind.email, 'a@b.gr'),
        _d(ContactKind.whatsapp, '', primary: true),
      ]);
      expect(out.map((m) => m.isPrimary), [false, true, false, true, false]);
    });

    test('Telegram usernames lose the @', () {
      expect(
        cleanMethods([_d(ContactKind.telegram, '@ann_k')]).single.value,
        'ann_k',
      );
    });
  });

  group('numberFor (F-010: number apps default to the primary mobile)', () {
    final mobile = _m(ContactKind.phone, '691 111', label: 'mobile');
    final primaryMobile = _m(
      ContactKind.phone,
      '691 222',
      label: 'mobile',
      primary: true,
    );
    final home = _m(ContactKind.phone, '210 333', label: 'home', primary: true);

    test('an app with its own number uses it', () {
      final wa = _m(ContactKind.whatsapp, '+30 699');
      expect(numberFor(wa, [mobile, wa]), '+30 699');
    });

    test('an empty app uses the primary mobile, else the first mobile', () {
      final wa = _m(ContactKind.whatsapp, '');
      expect(numberFor(wa, [mobile, primaryMobile, wa]), '691 222');
      expect(numberFor(wa, [home, mobile, wa]), '691 111');
    });

    test('no mobile number: none (unlabelled numbers count as mobile)', () {
      final wa = _m(ContactKind.whatsapp, '');
      expect(numberFor(wa, [home, wa]), isNull);
      final plain = _m(ContactKind.phone, '691 444');
      expect(numberFor(wa, [plain, wa]), '691 444');
    });

    test('a Telegram username is not a number', () {
      final tg = _m(ContactKind.telegram, 'ann_k');
      expect(numberFor(tg, [mobile, tg]), isNull);
    });
  });
}

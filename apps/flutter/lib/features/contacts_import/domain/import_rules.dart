import 'package:kinlines/core/platform/contacts_source.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method_rules.dart';
import 'package:kinlines/features/dates/domain/date_rules.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';

/// What importing one phone contact creates (BR-CONTACT-01).
typedef ImportedPerson = ({
  PersonDraft person,
  List<ContactMethodDraft> methods,
  StoredDate? birthday,
});

String? _clean(String? s, {int max = maxNameLength}) {
  final t = s?.trim() ?? '';
  if (t.isEmpty) return null;
  return t.length > max ? t.substring(0, max).trim() : t;
}

String? _labelKey(PhoneLabel? l) => switch (l) {
  null => null,
  PhoneLabel.mobile => MethodLabel.mobile.key,
  PhoneLabel.home => MethodLabel.home.key,
  PhoneLabel.work => MethodLabel.work.key,
  PhoneLabel.other => MethodLabel.other.key,
};

ContactKind _kindOf(PhoneApp app) => switch (app) {
  PhoneApp.whatsapp => ContactKind.whatsapp,
  PhoneApp.viber => ContactKind.viber,
  PhoneApp.signal => ContactKind.signal,
  PhoneApp.telegram => ContactKind.telegram,
};

String _emailKey(String e) => e.trim().toLowerCase();

/// BR-CONTACT-01/04: a phone contact as a person draft, methods and birthday.
/// Numbers appear once per normalized value (the spike found one copy per
/// linked app); apps on the default mobile number get an empty value so they
/// follow it (F-010).
ImportedPerson mapPhoneContact(
  PhoneContact c, {
  required String circleId,
  String? region,
}) {
  final first = _clean(c.firstName) ?? _clean(c.displayName) ?? '?';
  final person = PersonDraft(
    firstName: first,
    lastName: _clean(c.lastName),
    displayName: _clean(c.nickname),
    circleId: circleId,
  );

  final phones = <ContactMethodDraft>[];
  final seenNumbers = <String>{};
  for (final n in c.numbers) {
    if (n.number.trim().isEmpty) continue;
    if (!seenNumbers.add(phoneKey(n.number, region: region))) continue;
    phones.add(
      ContactMethodDraft(
        kind: ContactKind.phone,
        value: n.number,
        label: _labelKey(n.label),
        isPrimary: n.isPrimary,
      ),
    );
  }
  final emails = <ContactMethodDraft>[];
  final seenEmails = <String>{};
  for (final e in c.emails) {
    if (e.address.trim().isEmpty || !seenEmails.add(_emailKey(e.address))) {
      continue;
    }
    emails.add(
      ContactMethodDraft(
        kind: ContactKind.email,
        value: e.address,
        label: _labelKey(
          e.label == PhoneLabel.mobile ? PhoneLabel.other : e.label,
        ),
        isPrimary: e.isPrimary,
      ),
    );
  }
  final cleaned = cleanMethods([...phones, ...emails]);

  // The number an app follows when its value is empty.
  final asMethods = [
    for (final (i, d) in cleaned.indexed)
      ContactMethod(
        id: '$i',
        personId: '',
        kind: d.kind,
        value: d.value,
        label: d.label,
        isPrimary: d.isPrimary,
      ),
  ];
  final defaultNumber = numberFor(
    const ContactMethod(
      id: '',
      personId: '',
      kind: ContactKind.whatsapp,
      value: '',
    ),
    asMethods,
  );
  final defaultKey = defaultNumber == null
      ? null
      : phoneKey(defaultNumber, region: region);

  final apps = [
    for (final app in PhoneApp.values)
      if (c.apps.containsKey(app))
        ContactMethodDraft(
          kind: _kindOf(app),
          value: switch (c.apps[app]) {
            final String n when phoneKey(n, region: region) != defaultKey => n,
            _ => '',
          },
        ),
  ];

  StoredDate? birthday;
  if (c.birthday case (:final month, :final day, :final year)) {
    final date = StoredDate(month, day, year: year);
    final valid = validateDate(
      DateDraft(kind: DateKind.birthday, date: date),
      const [],
    );
    birthday = valid is DateValid ? date : null;
  }

  return (person: person, methods: [...cleaned, ...apps], birthday: birthday);
}

/// BR-CONTACT-03: the methods in [incoming] that the person doesn't have yet
/// (numbers by normalized value, emails case-insensitively, apps by kind).
/// Never changes [existing]; a new phone / email is primary only when the
/// person has none of that kind.
List<ContactMethodDraft> newMethodsFromPhone({
  required List<ContactMethod> existing,
  required List<ContactMethodDraft> incoming,
  String? region,
}) {
  final numbers = {
    for (final m in existing)
      if (m.kind == ContactKind.phone) phoneKey(m.value, region: region),
  };
  final emails = {
    for (final m in existing)
      if (m.kind == ContactKind.email) _emailKey(m.value),
  };
  final kinds = {for (final m in existing) m.kind};
  final hasPrimary = {
    for (final m in existing)
      if (m.kind.hasPrimary) m.kind,
  };

  final added = <ContactMethodDraft>[];
  for (final d in incoming) {
    final isNew = switch (d.kind) {
      ContactKind.phone => numbers.add(phoneKey(d.value, region: region)),
      ContactKind.email => emails.add(_emailKey(d.value)),
      _ => !kinds.contains(d.kind),
    };
    if (!isNew) continue;
    kinds.add(d.kind);
    final primary = d.kind.hasPrimary && hasPrimary.add(d.kind);
    added.add(d.copyWith(id: null, isPrimary: primary));
  }
  return added;
}

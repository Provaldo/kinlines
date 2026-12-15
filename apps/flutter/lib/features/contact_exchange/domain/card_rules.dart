import 'dart:convert';

import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method_rules.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';

const maxCardLabelLength = 30;
const maxCardFieldLength = 80;
const maxCardNoteLength = 140;

enum CardField { label, firstName, lastName, title, company, note }

enum CardError { required, tooLong }

/// Checks a card draft; empty map when valid. Methods are checked with
/// `validateContactMethod` by the editor (F-010).
Map<CardField, CardError> validateCard(MyCardDraft d) {
  final errors = <CardField, CardError>{};
  void check(CardField f, String? v, int max, {bool required = false}) {
    final t = v?.trim() ?? '';
    if (required && t.isEmpty) {
      errors[f] = CardError.required;
    } else if (t.length > max) {
      errors[f] = CardError.tooLong;
    }
  }

  check(CardField.label, d.label, maxCardLabelLength, required: true);
  check(CardField.firstName, d.firstName, maxNameLength, required: true);
  check(CardField.lastName, d.lastName, maxNameLength);
  check(CardField.title, d.title, maxCardFieldLength);
  check(CardField.company, d.company, maxCardFieldLength);
  check(CardField.note, d.note, maxCardNoteLength);
  return errors;
}

String? _trim(String? s) {
  final t = s?.trim() ?? '';
  return t.isEmpty ? null : t;
}

/// The draft as stored: trimmed, empty fields null, methods cleaned (F-010).
MyCardDraft cleanCard(MyCardDraft d) => MyCardDraft(
  label: d.label.trim(),
  firstName: d.firstName.trim(),
  lastName: _trim(d.lastName),
  title: _trim(d.title),
  company: _trim(d.company),
  note: _trim(d.note),
  methods: cleanMethods([for (final m in d.methods) m.copyWith(id: null)]),
);

/// BR-CARD-01: what my card shares. Number apps with no number of their own
/// get the number they use (F-010), so the receiver gets something usable;
/// apps with nothing to share are left out.
SharedCard sharedFromMyCard(MyCard c) => SharedCard(
  firstName: c.firstName,
  lastName: c.lastName,
  title: c.title,
  company: c.company,
  note: c.note,
  methods: _resolved(c.methods),
);

/// BR-CARD-01: a person's name and only the [picked] methods (never notes,
/// facts, dates, interactions, important people or circle).
SharedCard sharedFromPerson(Person p, List<ContactMethod> picked) => SharedCard(
  firstName: p.firstName,
  lastName: p.lastName,
  methods: _resolved([
    for (final m in picked) ContactMethodDraft.fromMethod(m),
  ]),
);

List<ContactMethodDraft> _resolved(List<ContactMethodDraft> drafts) {
  final asMethods = [
    for (final (i, d) in drafts.indexed)
      ContactMethod(
        id: '$i',
        personId: '',
        kind: d.kind,
        value: d.value,
        label: d.label,
        isPrimary: d.isPrimary,
      ),
  ];
  return [
    for (final m in asMethods)
      if (m.value.isNotEmpty)
        ContactMethodDraft.fromMethod(m).copyWith(id: null)
      else if (numberFor(m, asMethods) case final String number)
        ContactMethodDraft(kind: m.kind, value: number),
  ];
}

/// `[{"kind":"phone","value":"…","label":"mobile","primary":true}]`.
String encodeCardMethods(List<ContactMethodDraft> methods) => jsonEncode([
  for (final m in methods)
    {
      'kind': m.kind.key,
      'value': m.value,
      if (m.label != null) 'label': m.label,
      if (m.isPrimary) 'primary': true,
    },
]);

List<ContactMethodDraft> decodeCardMethods(String json) => [
  for (final item in jsonDecode(json) as List)
    if (item case final Map<String, dynamic> m)
      ContactMethodDraft(
        kind: ContactKind.fromKey(m['kind'] as String? ?? ''),
        value: m['value'] as String? ?? '',
        label: m['label'] as String?,
        isPrimary: m['primary'] == true,
      ),
];

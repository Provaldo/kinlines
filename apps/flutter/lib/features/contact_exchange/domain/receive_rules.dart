import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method_rules.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';

/// What adding a received card creates (BR-CARD-03).
typedef ReceivedPerson = ({
  PersonDraft person,
  List<ContactMethodDraft> methods,
  FactDraft? occupation,
});

/// BR-CARD-03: the person a received card belongs to, if any: someone
/// whose number matches after normalizing (BR-CONTACT-04) or whose email
/// matches ignoring case. [living] are the methods of people who aren't
/// deleted. App handles don't count (too easy to collide).
String? matchPerson(
  SharedCard card,
  List<ContactMethod> living, {
  String? region,
}) {
  final numbers = {
    for (final m in card.methods)
      if (m.kind == ContactKind.phone) phoneKey(m.value, region: region),
  };
  final emails = {
    for (final m in card.methods)
      if (m.kind == ContactKind.email) m.value.trim().toLowerCase(),
  };
  for (final m in living) {
    final hit = switch (m.kind) {
      ContactKind.phone => numbers.contains(phoneKey(m.value, region: region)),
      ContactKind.email => emails.contains(m.value.trim().toLowerCase()),
      _ => false,
    };
    if (hit) return m.personId;
  }
  return null;
}

String? _clean(String? s, int max) {
  final t = s?.trim() ?? '';
  if (t.isEmpty) return null;
  return t.length > max ? t.substring(0, max).trim() : t;
}

/// BR-CARD-03/04: the person, methods and occupation fact for [card].
/// The card's note ("What I do") is theirs, not the user's, so it isn't kept
/// as the person's notes.
ReceivedPerson receivedPerson(
  SharedCard card, {
  required String circleId,
  required DateTime metOn,
  String? metWhere,
}) {
  final job = [?_clean(card.title, 80), ?_clean(card.company, 80)].join(' · ');
  return (
    person: PersonDraft(
      firstName: _clean(card.firstName, maxNameLength) ?? '?',
      lastName: _clean(card.lastName, maxNameLength),
      circleId: circleId,
      metWhere: _clean(metWhere, maxMetWhereLength),
      metOn: metOn,
    ),
    methods: cleanMethods([
      for (final m in card.methods)
        if (m.value.trim().isNotEmpty) m.copyWith(id: null),
    ]),
    occupation: job.isEmpty
        ? null
        : FactDraft(type: FactType.occupation, body: job),
  );
}

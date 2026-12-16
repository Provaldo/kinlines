import 'package:flutter_contacts/flutter_contacts.dart' as fc;
import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';

/// [SharedCard] ⇄ vCard 3.0 (ADR-0019, BR-CARD-05), through the pure-Dart
/// vCard reader / writer of `flutter_contacts` (no permission, no platform
/// call). Chat apps travel as `X-SOCIALPROFILE` labelled with the app.
class VCardCodec {
  const new();

  static fc.Label<fc.PhoneLabel> _phoneLabel(String? l) => fc.Label(switch (l) {
    'home' => fc.PhoneLabel.home,
    'work' => fc.PhoneLabel.work,
    'other' => fc.PhoneLabel.other,
    _ => fc.PhoneLabel.mobile,
  });

  static fc.Label<fc.EmailLabel> _emailLabel(String? l) => fc.Label(switch (l) {
    'work' => fc.EmailLabel.work,
    'other' => fc.EmailLabel.other,
    _ => fc.EmailLabel.home,
  });

  static fc.Label<fc.SocialMediaLabel> _socialLabel(ContactKind k) =>
      switch (k) {
        ContactKind.facebook => const fc.Label(fc.SocialMediaLabel.facebook),
        ContactKind.linkedin => const fc.Label(fc.SocialMediaLabel.linkedIn),
        _ => fc.Label(fc.SocialMediaLabel.custom, k.key),
      };

  /// The vCard text of [card].
  String encode(SharedCard card) {
    final contact = fc.Contact(
      name: fc.Name(first: card.firstName, last: card.lastName),
      organizations: [
        if (card.title != null || card.company != null)
          fc.Organization(name: card.company, jobTitle: card.title),
      ],
      phones: [
        for (final m in card.methods)
          if (m.kind == ContactKind.phone)
            fc.Phone(
              number: m.value,
              label: _phoneLabel(m.label),
              isPrimary: m.isPrimary,
            ),
      ],
      emails: [
        for (final m in card.methods)
          if (m.kind == ContactKind.email)
            fc.Email(
              address: m.value,
              label: _emailLabel(m.label),
              isPrimary: m.isPrimary,
            ),
      ],
      // Chat apps and "Other" (with its own label) as X-SOCIALPROFILE: a
      // vCard URL loses custom labels, and "Other" needs its label (F-010).
      socialMedias: [
        for (final m in card.methods)
          if (m.kind.isApp)
            fc.SocialMedia(
              username: m.value,
              label: m.kind == ContactKind.other
                  ? fc.Label(fc.SocialMediaLabel.custom, m.label ?? m.kind.key)
                  : _socialLabel(m.kind),
            ),
      ],
      notes: [if (card.note != null) fc.Note(note: card.note!)],
      events: [
        if (card.birthday case final StoredDate b)
          fc.Event(
            year: b.year,
            month: b.month,
            day: b.day,
            label: const fc.Label(fc.EventLabel.birthday),
          ),
      ],
    );
    return fc.FlutterContacts.vCard.export(contact);
  }

  /// The cards in [vcard] (a `.vcf` may hold several). Unreadable → empty.
  List<SharedCard> decode(String vcard) {
    final List<fc.Contact> contacts;
    try {
      contacts = fc.FlutterContacts.vCard.import(vcard);
    } on Object {
      return const [];
    }
    return [for (final c in contacts) ?_toCard(c)];
  }

  static SharedCard? _toCard(fc.Contact c) {
    final first = (c.name?.first?.trim().isNotEmpty ?? false)
        ? c.name!.first!.trim()
        : c.displayName?.trim();
    if (first == null || first.isEmpty) return null;
    final org = c.organizations.firstOrNull;
    String? label(Object l) => switch (l) {
      fc.PhoneLabel.home || fc.EmailLabel.home => 'home',
      fc.PhoneLabel.work || fc.EmailLabel.work => 'work',
      fc.PhoneLabel.mobile || fc.PhoneLabel.iPhone => 'mobile',
      _ => 'other',
    };
    return SharedCard(
      firstName: first,
      lastName: c.name?.last?.trim().isEmpty ?? true
          ? null
          : c.name!.last!.trim(),
      title: org?.jobTitle,
      company: org?.name,
      note: c.notes.firstOrNull?.note,
      methods: [
        for (final p in c.phones)
          ContactMethodDraft(
            kind: ContactKind.phone,
            value: p.number,
            label: label(p.label.label),
            isPrimary: p.isPrimary ?? false,
          ),
        for (final e in c.emails)
          ContactMethodDraft(
            kind: ContactKind.email,
            value: e.address,
            label: label(e.label.label),
            isPrimary: e.isPrimary ?? false,
          ),
        for (final s in c.socialMedias)
          ContactMethodDraft(
            kind: switch (s.label.label) {
              fc.SocialMediaLabel.facebook => ContactKind.facebook,
              fc.SocialMediaLabel.linkedIn => ContactKind.linkedin,
              _ => ContactKind.fromKey(
                (s.label.customLabel ?? '').toLowerCase(),
              ),
            },
            value: s.username,
            label: switch (s.label.label) {
              fc.SocialMediaLabel.facebook ||
              fc.SocialMediaLabel.linkedIn => null,
              _
                  when ContactKind.fromKey(
                        (s.label.customLabel ?? '').toLowerCase(),
                      ) ==
                      ContactKind.other =>
                s.label.customLabel,
              _ => null,
            },
          ),
        // Websites from other apps' cards: labelled with their host.
        for (final w in c.websites)
          ContactMethodDraft(
            kind: ContactKind.other,
            value: w.url,
            label:
                w.label.customLabel ??
                switch (Uri.tryParse(w.url)?.host) {
                  final String host when host.isNotEmpty => host,
                  _ => w.url,
                },
          ),
      ],
    );
  }
}

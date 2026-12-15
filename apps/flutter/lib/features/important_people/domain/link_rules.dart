import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:kinlines/features/important_people/domain/person_link.dart';

part 'link_rules.freezed.dart';

const maxLinkNameLength = 80;

enum LinkError { targetRequired, self, duplicate, petNeedsName, tooLong }

@freezed
sealed class LinkValidation with _$LinkValidation {
  /// [draft] is cleaned (trimmed, empty optionals as null).
  const factory valid(LinkDraft draft) = LinkValid;

  const factory invalid(LinkError error) = LinkInvalid;
}

/// BR-LINK-01 / BR-LINK-03 for a link owned by [ownerId]. [existing] are the
/// links touching the owner (either direction); [editingId] is the link
/// being edited.
LinkValidation validateLink(
  String ownerId,
  LinkDraft input,
  List<PersonLink> existing, {
  String? editingId,
}) {
  String? clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  final draft = input.copyWith(
    name: input.relatedPersonId == null ? clean(input.name) : null,
    notes: clean(input.notes),
  );
  final target = draft.relatedPersonId;

  if (target == null && draft.name == null) {
    return const LinkValidation.invalid(LinkError.targetRequired);
  }
  if ((draft.name?.length ?? 0) > maxLinkNameLength) {
    return const LinkValidation.invalid(LinkError.tooLong);
  }
  if (draft.relation == Relation.pet && target != null) {
    return const LinkValidation.invalid(LinkError.petNeedsName);
  }
  if (target == ownerId) return const LinkValidation.invalid(LinkError.self);

  if (target != null) {
    final duplicate = existing.any(
      (l) =>
          l.id != editingId &&
          ((l.personId == ownerId &&
                  l.relatedPersonId == target &&
                  l.relation == draft.relation) ||
              (l.personId == target &&
                  l.relatedPersonId == ownerId &&
                  l.relation == draft.relation.reverse)),
    );
    if (duplicate) return const LinkValidation.invalid(LinkError.duplicate);
  }
  return LinkValidation.valid(draft);
}

/// BR-LINK-02: the entries [personId]'s profile shows, own links first (in
/// the given order), then links from others pointing at them, reversed.
List<ImportantPersonEntry> entriesFor(
  String personId,
  Iterable<PersonLink> links,
) => [
  for (final l in links)
    if (l.personId == personId)
      ImportantPersonEntry(
        linkId: l.id,
        relation: l.relation,
        relatedPersonId: l.relatedPersonId,
        name: l.name,
        notes: l.notes,
      )
    else if (l.relatedPersonId == personId)
      ImportantPersonEntry(
        linkId: l.id,
        relation: l.relation.reverse,
        relatedPersonId: l.personId,
        notes: l.notes,
        isReverse: true,
      ),
];

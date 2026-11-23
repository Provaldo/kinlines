import 'package:freezed_annotation/freezed_annotation.dart';

part 'person_link.freezed.dart';

/// Relations (data-model.md). Stored by name.
enum Relation {
  partner,
  parent,
  child,
  sibling,
  friend,
  colleague,
  boss,
  employee,
  pet,
  other;

  /// BR-LINK-02: how the other side sees this relation.
  Relation get reverse => switch (this) {
    parent => child,
    child => parent,
    boss => employee,
    employee => boss,
    _ => this,
  };

  static Relation fromName(String name) =>
      values.asNameMap()[name] ?? Relation.other;
}

/// An important person *to* [personId] (glossary): either another person in
/// the app ([relatedPersonId]) or a free-text [name] (BR-LINK-01).
@freezed
abstract class PersonLink with _$PersonLink {
  const factory({
    required String id,
    required String personId,
    required Relation relation,
    String? relatedPersonId,
    String? name,
    String? notes,
  }) = _PersonLink;
}

/// User input for creating or editing a link, from the owner's point of view.
@freezed
abstract class LinkDraft with _$LinkDraft {
  const factory({
    required Relation relation,
    String? relatedPersonId,
    String? name,
    String? notes,
  }) = _LinkDraft;
}

/// A row in a profile's "Important people" section, already seen from that
/// profile: reversed links have the reverse relation and point back at the
/// link's owner (BR-LINK-02).
@freezed
abstract class ImportantPersonEntry with _$ImportantPersonEntry {
  const factory({
    required String linkId,
    required Relation relation,
    String? relatedPersonId,
    String? name,
    String? notes,
    @Default(false) bool isReverse,
  }) = _ImportantPersonEntry;
}

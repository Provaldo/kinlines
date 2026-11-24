import 'package:freezed_annotation/freezed_annotation.dart';

part 'person.freezed.dart';

/// Someone in the user's social world (glossary). M1 fields (F-001).
@freezed
abstract class Person with _$Person {
  const factory({
    required String id,
    required String circleId,
    required String firstName,
    required DateTime createdAt,
    String? lastName,

    /// Nickname shown in lists (BR-PERSON-02).
    String? displayName,
    String? notes,
    @Default(false) bool isFavorite,

    /// Set when archived (BR-PERSON-05).
    DateTime? archivedAt,

    /// The phone contact this person was imported from (F-010).
    String? phoneContactId,

    /// Last import / "Update from phone" (F-010).
    DateTime? phoneContactSyncedAt,

    /// Where we met (F-015, BR-CARD-04).
    String? metWhere,

    /// When we met: local day as UTC midnight (F-015).
    DateTime? metOn,
  }) = _Person;

  const new _();

  bool get isArchived => archivedAt != null;
}

/// User input for creating or editing a person.
@freezed
abstract class PersonDraft with _$PersonDraft {
  const factory({
    required String firstName,
    required String circleId,
    String? lastName,
    String? displayName,
    String? notes,

    /// F-015.
    String? metWhere,
    DateTime? metOn,
  }) = _PersonDraft;

  factory fromPerson(Person p) => PersonDraft(
    firstName: p.firstName,
    lastName: p.lastName,
    displayName: p.displayName,
    notes: p.notes,
    circleId: p.circleId,
    metWhere: p.metWhere,
    metOn: p.metOn,
  );
}

/// Which people a list shows (F-001 filters).
@freezed
sealed class PeopleFilter with _$PeopleFilter {
  const factory all() = AllPeople;

  /// BR-PERSON-07.
  const factory favorites() = FavoritePeople;

  /// BR-PERSON-05: the only filter that shows archived people.
  const factory archived() = ArchivedPeople;

  const factory circle(String circleId) = PeopleInCircle;
}

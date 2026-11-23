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
  }) = _PersonDraft;

  factory fromPerson(Person p) => PersonDraft(
    firstName: p.firstName,
    lastName: p.lastName,
    displayName: p.displayName,
    notes: p.notes,
    circleId: p.circleId,
  );
}

/// Which people a list shows (F-001 filters).
sealed class PeopleFilter {
  const new();
}

final class AllPeople extends PeopleFilter {
  const new();
}

final class FavoritePeople extends PeopleFilter {
  const new();
}

final class ArchivedPeople extends PeopleFilter {
  const new();
}

final class PeopleInCircle extends PeopleFilter {
  const new(this.circleId);

  final String circleId;
}

import 'package:circles/features/people/domain/person.dart';

/// People storage (F-001). Drafts are validated with `validatePerson`
/// before calling this.
abstract interface class PeopleRepository {
  /// People for [filter] matching [search] (BR-PERSON-04), sorted with
  /// favorites first (BR-PERSON-03/07). Archived people appear only with
  /// [ArchivedPeople] (BR-PERSON-05); deleted people never. Reactive.
  Stream<List<Person>> watchPeople({
    PeopleFilter filter = const AllPeople(),
    String search = '',
  });

  /// One person (archived included), or null once deleted. Reactive.
  Stream<Person?> watchPerson(String id);

  Future<Person> create(PersonDraft draft);

  Future<void> update(String id, PersonDraft draft);

  Future<void> setFavorite(String id, {required bool favorite});

  Future<void> setArchived(String id, {required bool archived});

  /// Soft delete (BR-PERSON-06, BR-DATA-01).
  Future<void> delete(String id);

  Future<void> undoDelete(String id);
}

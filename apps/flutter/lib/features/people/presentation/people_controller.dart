import 'package:circles/features/people/data/people_providers.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'people_controller.g.dart';

/// People for a filter + search (reactive, sorted; BR-PERSON-03/04/07).
@riverpod
Stream<List<Person>> people(
  Ref ref, {
  required PeopleFilter filter,
  required String search,
}) => ref
    .watch(peopleRepositoryProvider)
    .watchPeople(filter: filter, search: search);

/// One person, or null once deleted.
@riverpod
Stream<Person?> person(Ref ref, String id) =>
    ref.watch(peopleRepositoryProvider).watchPerson(id);

/// Person actions used by the UI (F-001). Drafts must be validated with
/// `validatePerson` first.
@Riverpod(keepAlive: true)
class PeopleController extends _$PeopleController {
  @override
  void build() {}

  Future<Person> create(PersonDraft draft) =>
      ref.read(peopleRepositoryProvider).create(draft);

  Future<void> update(String id, PersonDraft draft) =>
      ref.read(peopleRepositoryProvider).update(id, draft);

  Future<void> setFavorite(String id, {required bool favorite}) =>
      ref.read(peopleRepositoryProvider).setFavorite(id, favorite: favorite);

  Future<void> setArchived(String id, {required bool archived}) =>
      ref.read(peopleRepositoryProvider).setArchived(id, archived: archived);

  Future<void> delete(String id) =>
      ref.read(peopleRepositoryProvider).delete(id);

  Future<void> undoDelete(String id) =>
      ref.read(peopleRepositoryProvider).undoDelete(id);
}

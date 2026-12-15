import 'dart:async';

import 'package:kinlines/features/people/domain/people_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';

/// In-memory [PeopleRepository] for widget tests. Uses the same domain rules
/// (search, sorting) as the real repository.
class FakePeopleRepository implements PeopleRepository {
  final _people = <String, Person>{};
  final _deleted = <String>{};
  final _changes = StreamController<void>.broadcast();
  var _seq = 0;

  /// Emits after every change (lets other fakes react, like the real DB).
  Stream<void> get changes => _changes.stream;
  DateTime now = DateTime.utc(2026, 11, 23);

  List<Person> get all => [
    for (final p in _people.values)
      if (!_deleted.contains(p.id)) p,
  ];

  Person? byName(String firstName) =>
      all.where((p) => p.firstName == firstName).firstOrNull;

  /// Adds people directly (test setup).
  Person seed(
    String firstName, {
    String circleId = 'friends',
    String? lastName,
    String? displayName,
    String? notes,
    bool favorite = false,
    bool archived = false,
    String? phoneContactId,
  }) {
    final p = Person(
      id: 'person-${_seq++}',
      circleId: circleId,
      firstName: firstName,
      lastName: lastName,
      displayName: displayName,
      notes: notes,
      isFavorite: favorite,
      archivedAt: archived ? now : null,
      phoneContactId: phoneContactId,
      createdAt: now.add(Duration(seconds: _seq)),
    );
    _people[p.id] = p;
    _changes.add(null);
    return p;
  }

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  @override
  Stream<List<Person>> watchPeople({
    PeopleFilter filter = const AllPeople(),
    String search = '',
  }) => _watch(
    () => sortPeople(
      all.where((p) {
        final inFilter = switch (filter) {
          AllPeople() => !p.isArchived,
          FavoritePeople() => !p.isArchived && p.isFavorite,
          ArchivedPeople() => p.isArchived,
          PeopleInCircle(:final circleId) =>
            !p.isArchived && p.circleId == circleId,
        };
        return inFilter && matchesSearch(p, search);
      }),
    ),
  );

  @override
  Stream<Person?> watchPerson(String id) =>
      _watch(() => _deleted.contains(id) ? null : _people[id]);

  @override
  Future<Person> create(PersonDraft d) async {
    final p = seed(
      d.firstName,
      circleId: d.circleId,
      lastName: d.lastName,
      displayName: d.displayName,
      notes: d.notes,
    );
    if (d.metWhere == null && d.metOn == null) return p;
    _change(p.id, (x) => x.copyWith(metWhere: d.metWhere, metOn: d.metOn));
    return _people[p.id]!;
  }

  void _change(String id, Person Function(Person) f) {
    _people[id] = f(_people[id]!);
    _changes.add(null);
  }

  @override
  Future<void> update(String id, PersonDraft d) async => _change(
    id,
    (p) => p.copyWith(
      firstName: d.firstName,
      lastName: d.lastName,
      displayName: d.displayName,
      notes: d.notes,
      circleId: d.circleId,
      metWhere: d.metWhere,
      metOn: d.metOn,
    ),
  );

  @override
  Future<void> setFavorite(String id, {required bool favorite}) async =>
      _change(id, (p) => p.copyWith(isFavorite: favorite));

  @override
  Future<void> setArchived(String id, {required bool archived}) async =>
      _change(id, (p) => p.copyWith(archivedAt: archived ? now : null));

  @override
  Stream<Set<String>> watchLinkedPhoneContactIds() =>
      _watch(() => {for (final p in all) ?p.phoneContactId});

  @override
  Future<void> linkPhoneContact(String id, String phoneContactId) async =>
      _change(
        id,
        (p) => p.copyWith(
          phoneContactId: phoneContactId,
          phoneContactSyncedAt: now,
        ),
      );

  @override
  Future<void> delete(String id) async {
    _deleted.add(id);
    _changes.add(null);
  }

  @override
  Future<void> undoDelete(String id) async {
    _deleted.remove(id);
    _changes.add(null);
  }
}

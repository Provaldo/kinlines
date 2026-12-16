import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/core/utils/text_normalize.dart';
import 'package:kinlines/features/people/domain/people_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';
import 'package:uuid/uuid.dart';

/// drift implementation of [PeopleRepository] (F-001).
///
/// Filtering and search run in SQL on the stored `search_key`; sorting uses
/// the domain comparator ([comparePeople]) so it matches BR-PERSON-03
/// exactly (lists are small enough: ~1,000 people at most).
class DriftPeopleRepository implements PeopleRepository {
  new(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  DateTime get _now => _clock.now().toUtc();

  $PeopleTable get _people => _db.people;

  @override
  Stream<List<Person>> watchPeople({
    PeopleFilter filter = const AllPeople(),
    String search = '',
  }) {
    final query = _db.select(_people)
      ..where((p) {
        var where = p.deletedAt.isNull();
        where &= filter is ArchivedPeople
            ? p.archivedAt.isNotNull()
            : p.archivedAt.isNull();
        where &= switch (filter) {
          FavoritePeople() => p.isFavorite.equals(true),
          PeopleInCircle(:final circleId) => p.circleId.equals(circleId),
          AllPeople() || ArchivedPeople() => const Constant(true),
        };
        for (final word in _searchWords(search)) {
          // " " + search_key LIKE "% word%" = some name word starts with it.
          where &= (const Constant(' ') + p.searchKey).like(
            '% ${_escapeLike(word)}%',
            escapeChar: r'\',
          );
        }
        return where;
      });
    return query.watch().map((rows) => sortPeople(rows.map(toDomain)));
  }

  @override
  Stream<Person?> watchPerson(String id) =>
      (_db.select(_people)
            ..where((p) => p.id.equals(id) & p.deletedAt.isNull()))
          .watchSingleOrNull()
          .map((row) => row == null ? null : toDomain(row));

  @override
  Stream<Set<String>> watchLinkedPhoneContactIds() =>
      (_db.selectOnly(_people)
            ..addColumns([_people.phoneContactId])
            ..where(
              _people.deletedAt.isNull() & _people.phoneContactId.isNotNull(),
            ))
          .watch()
          .map(
            (rows) => {for (final r in rows) ?r.read(_people.phoneContactId)},
          );

  @override
  Future<void> linkPhoneContact(String id, String phoneContactId) => _write(
    id,
    PeopleCompanion(
      phoneContactId: Value(phoneContactId),
      phoneContactSyncedAt: Value(_now),
    ),
  );

  @override
  Future<Person> create(PersonDraft draft) async {
    final now = _now;
    final row = await _db
        .into(_people)
        .insertReturning(
          PeopleCompanion.insert(
            id: const Uuid().v4(),
            circleId: draft.circleId,
            firstName: draft.firstName,
            lastName: Value(draft.lastName),
            displayName: Value(draft.displayName),
            notes: Value(draft.notes),
            metWhere: Value(draft.metWhere),
            metOn: Value(_dayOrNull(draft.metOn)),
            searchKey: Value(_searchKey(draft)),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return toDomain(row);
  }

  @override
  Future<void> update(String id, PersonDraft draft) => _write(
    id,
    PeopleCompanion(
      circleId: Value(draft.circleId),
      firstName: Value(draft.firstName),
      lastName: Value(draft.lastName),
      displayName: Value(draft.displayName),
      notes: Value(draft.notes),
      metWhere: Value(draft.metWhere),
      metOn: Value(_dayOrNull(draft.metOn)),
      searchKey: Value(_searchKey(draft)),
    ),
  );

  @override
  Future<void> setFavorite(String id, {required bool favorite}) =>
      _write(id, PeopleCompanion(isFavorite: Value(favorite)));

  @override
  Future<void> setArchived(String id, {required bool archived}) =>
      _write(id, PeopleCompanion(archivedAt: Value(archived ? _now : null)));

  @override
  Future<void> delete(String id) =>
      _write(id, PeopleCompanion(deletedAt: Value(_now)));

  @override
  Future<void> undoDelete(String id) =>
      _write(id, const PeopleCompanion(deletedAt: Value(null)));

  Future<void> _write(String id, PeopleCompanion changes) =>
      (_db.update(_people)..where((p) => p.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(_now)),
      );

  static String _searchKey(PersonDraft d) => searchKeyOf(
    Person(
      id: '',
      circleId: d.circleId,
      firstName: d.firstName,
      lastName: d.lastName,
      displayName: d.displayName,
      createdAt: DateTime.utc(0),
    ),
  );

  /// Local day `YYYY-MM-DD` (F-015, like follow-ups).
  static String? _dayOrNull(DateTime? d) => d == null
      ? null
      : '${d.year.toString().padLeft(4, '0')}-'
            '${d.month.toString().padLeft(2, '0')}-'
            '${d.day.toString().padLeft(2, '0')}';

  static DateTime? _parseDay(String? s) {
    if (s == null) return null;
    final p = s.split('-').map(int.parse).toList();
    return DateTime.utc(p[0], p[1], p[2]);
  }

  static Iterable<String> _searchWords(String search) =>
      normalizeSearch(search).split(' ').where((w) => w.isNotEmpty);

  static String _escapeLike(String s) =>
      s.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}');

  /// Row → entity (also read by the F-023 export).
  static Person toDomain(PersonRow r) => Person(
    id: r.id,
    circleId: r.circleId,
    firstName: r.firstName,
    lastName: r.lastName,
    displayName: r.displayName,
    notes: r.notes,
    isFavorite: r.isFavorite,
    archivedAt: r.archivedAt,
    phoneContactId: r.phoneContactId,
    phoneContactSyncedAt: r.phoneContactSyncedAt,
    metWhere: r.metWhere,
    metOn: _parseDay(r.metOn),
    createdAt: r.createdAt,
  );
}

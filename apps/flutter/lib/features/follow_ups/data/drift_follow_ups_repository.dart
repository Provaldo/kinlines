import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/core/utils/day_time.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/domain/follow_ups_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:uuid/uuid.dart';

/// drift implementation of [FollowUpsRepository] (F-006).
class DriftFollowUpsRepository implements FollowUpsRepository {
  new(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  DateTime get _now => _clock.now().toUtc();

  $FollowUpsTable get _items => _db.followUps;

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static DateTime _parseDay(String s) {
    final p = s.split('-').map(int.parse).toList();
    return DateTime.utc(p[0], p[1], p[2]);
  }

  @override
  Stream<List<FollowUp>> watchOpen(String personId) =>
      (_db.select(_items)
            ..where(
              (f) =>
                  f.personId.equals(personId) &
                  f.deletedAt.isNull() &
                  f.status.equals(FollowUpStatus.open.name),
            )
            ..orderBy([
              (f) => OrderingTerm.asc(f.dueDate),
              (f) => OrderingTerm.asc(f.createdAt),
            ]))
          .watch()
          .map((rows) => rows.map(_toDomain).toList());

  @override
  Stream<List<(FollowUp, Person)>> watchOpenActive() {
    final people = _db.people;
    final query =
        _db.select(_items).join([
          innerJoin(people, people.id.equalsExp(_items.personId)),
        ])..where(
          _items.deletedAt.isNull() &
              _items.status.equals(FollowUpStatus.open.name) &
              people.deletedAt.isNull() &
              people.archivedAt.isNull(),
        );
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          (_toDomain(r.readTable(_items)), _person(r.readTable(people))),
      ],
    );
  }

  @override
  Future<FollowUp> create(String personId, FollowUpDraft draft) async {
    final now = _now;
    final row = await _db
        .into(_items)
        .insertReturning(
          FollowUpsCompanion.insert(
            id: const Uuid().v4(),
            personId: personId,
            dueDate: _day(draft.dueDate),
            topics: Value(draft.topics),
            notify: Value(draft.notify),
            dueTime: Value(draft.dueTime?.format()),
            origin: Value(draft.origin.key),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return _toDomain(row);
  }

  @override
  Future<void> update(String id, FollowUpDraft draft) => _write(
    id,
    FollowUpsCompanion(
      dueDate: Value(_day(draft.dueDate)),
      topics: Value(draft.topics),
      notify: Value(draft.notify),
      dueTime: Value(draft.dueTime?.format()),
    ),
  );

  @override
  Future<void> setStatus(
    String id,
    FollowUpStatus status, {
    String? completedBy,
  }) => _write(
    id,
    FollowUpsCompanion(
      status: Value(status.name),
      completedByInteractionId: Value(completedBy),
    ),
  );

  @override
  Future<void> reopen(String id) => _write(
    id,
    FollowUpsCompanion(
      status: Value(FollowUpStatus.open.name),
      completedByInteractionId: const Value(null),
    ),
  );

  Future<void> _write(String id, FollowUpsCompanion changes) =>
      (_db.update(_items)..where((f) => f.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(_now)),
      );

  FollowUp _toDomain(FollowUpRow r) => FollowUp(
    id: r.id,
    personId: r.personId,
    dueDate: _parseDay(r.dueDate),
    topics: r.topics,
    status: FollowUpStatus.fromName(r.status),
    notify: r.notify ?? true, // v14 filled them; never null again
    completedByInteractionId: r.completedByInteractionId,
    dueTime: DayTime.tryParse(r.dueTime),
    origin: FollowUpOrigin.fromKey(r.origin),
    createdAt: r.createdAt.toUtc(),
  );

  Person _person(PersonRow r) => Person(
    id: r.id,
    circleId: r.circleId,
    firstName: r.firstName,
    lastName: r.lastName,
    displayName: r.displayName,
    notes: r.notes,
    isFavorite: r.isFavorite,
    archivedAt: r.archivedAt,
    createdAt: r.createdAt,
  );
}

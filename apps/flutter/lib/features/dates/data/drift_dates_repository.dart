import 'dart:convert';

import 'package:circles/core/database/app_database.dart';

import 'package:circles/features/dates/domain/dates_repository.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// drift implementation of [DatesRepository] (F-004).
class DriftDatesRepository implements DatesRepository {
  new(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  DateTime get _now => _clock.now().toUtc();

  $ImportantDatesTable get _dates => _db.importantDates;

  @override
  Stream<List<ImportantDate>> watchDates(String personId) =>
      (_db.select(_dates)
            ..where((d) => d.personId.equals(personId) & d.deletedAt.isNull()))
          .watch()
          .map(
            (rows) => rows.map(_toDomain).toList()
              ..sort(
                (a, b) => (a.date.month * 100 + a.date.day).compareTo(
                  b.date.month * 100 + b.date.day,
                ),
              ),
          );

  @override
  Stream<List<(ImportantDate, Person)>> watchActiveDates() {
    final people = _db.people;
    final query =
        _db.select(_dates).join([
          innerJoin(people, people.id.equalsExp(_dates.personId)),
        ])..where(
          _dates.deletedAt.isNull() &
              people.deletedAt.isNull() &
              people.archivedAt.isNull(),
        );
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          (_toDomain(r.readTable(_dates)), _person(r.readTable(people))),
      ],
    );
  }

  @override
  Future<ImportantDate> create(String personId, DateDraft draft) async {
    final now = _now;
    final row = await _db
        .into(_dates)
        .insertReturning(
          ImportantDatesCompanion.insert(
            id: const Uuid().v4(),
            personId: personId,
            kind: draft.kind.key,
            label: Value(draft.label),
            date: draft.date.storage,
            recurrence: Value(draft.recurrence.name),
            reminderOffsetsDays: Value(_offsets(draft.reminderOffsetsDays)),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return _toDomain(row);
  }

  @override
  Future<void> update(String id, DateDraft draft) => _write(
    id,
    ImportantDatesCompanion(
      kind: Value(draft.kind.key),
      label: Value(draft.label),
      date: Value(draft.date.storage),
      recurrence: Value(draft.recurrence.name),
      reminderOffsetsDays: Value(_offsets(draft.reminderOffsetsDays)),
    ),
  );

  @override
  Future<void> delete(String id) =>
      _write(id, ImportantDatesCompanion(deletedAt: Value(_now)));

  @override
  Future<void> undoDelete(String id) =>
      _write(id, const ImportantDatesCompanion(deletedAt: Value(null)));

  Future<void> _write(String id, ImportantDatesCompanion changes) =>
      (_db.update(_dates)..where((d) => d.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(_now)),
      );

  static String? _offsets(List<int>? o) => o == null ? null : jsonEncode(o);

  ImportantDate _toDomain(ImportantDateRow r) => ImportantDate(
    id: r.id,
    personId: r.personId,
    kind: DateKind.fromKey(r.kind),
    label: r.label,
    date: StoredDate.parse(r.date),
    reminderOffsetsDays: r.reminderOffsetsDays == null
        ? null
        : [
            for (final v in jsonDecode(r.reminderOffsetsDays!) as List)
              v as int,
          ],
    recurrence:
        Recurrence.values.asNameMap()[r.recurrence] ?? Recurrence.yearly,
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

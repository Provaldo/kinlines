import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/domain/circle_rules.dart';
import 'package:kinlines/features/circles/domain/circles_repository.dart';
import 'package:kinlines/features/reminders/domain/reminder_rules.dart';
import 'package:uuid/uuid.dart';

/// drift implementation of [CirclesRepository] (F-002).
class DriftCirclesRepository implements CirclesRepository {
  new(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  DateTime get _now => _clock.now().toUtc();

  $CirclesTable get _circles => _db.circles;
  $PeopleTable get _people => _db.people;

  @override
  Stream<List<CircleWithCount>> watchCircles() {
    final count = _people.id.count();
    final query =
        _db.select(_circles).join([
            leftOuterJoin(
              _people,
              _people.circleId.equalsExp(_circles.id) &
                  _people.deletedAt.isNull(),
              useColumns: false,
            ),
          ])
          ..addColumns([count])
          ..where(_circles.deletedAt.isNull())
          ..groupBy([_circles.id])
          ..orderBy([OrderingTerm.asc(_circles.sortOrder)]);

    return query.watch().map(
      (rows) => [
        for (final row in rows)
          CircleWithCount(
            circle: toDomain(row.readTable(_circles)),
            peopleCount: row.read(count) ?? 0,
          ),
      ],
    );
  }

  @override
  Future<Circle> create({required String name, required CircleColor color}) =>
      _db.transaction(() async {
        final active = await _activeCircles();
        final now = _now;
        final row = await _db
            .into(_circles)
            .insertReturning(
              CirclesCompanion.insert(
                id: const Uuid().v4(),
                name: Value(name),
                colorToken: color.name,
                sortOrder: nextSortOrder(active.map(toDomain).toList()),
                createdAt: now,
                updatedAt: now,
              ),
            );
        return toDomain(row);
      });

  @override
  Future<void> rename(String id, String name) =>
      _update(id, CirclesCompanion(name: Value(name)));

  @override
  Future<void> recolor(String id, CircleColor color) =>
      _update(id, CirclesCompanion(colorToken: Value(color.name)));

  @override
  Future<void> setReminderRules(String id, ReminderRules rules) => _update(
    id,
    CirclesCompanion(
      reminderRules: Value(rules.isDefault ? null : rules.toJsonString()),
    ),
  );

  @override
  Future<void> setOff(String id, {required bool off}) =>
      _db.transaction(() async {
        final active = (await _activeCircles()).map(toDomain);
        if (off && !canTurnOff(active, id)) throw const LastCircleException();
        await _update(id, CirclesCompanion(offAt: Value(off ? _now : null)));
      });

  @override
  Future<void> setPaused(String id, {required bool paused}) =>
      _update(id, CirclesCompanion(pausedAt: Value(paused ? _now : null)));

  @override
  Future<void> reorder(List<String> orderedIds) => _db.transaction(() async {
    for (final (i, id) in orderedIds.indexed) {
      await _update(id, CirclesCompanion(sortOrder: Value(i)));
    }
  });

  @override
  Future<CircleDeletion> delete(String id, {String? moveTo}) =>
      _db.transaction(() async {
        final active = await _activeCircles();
        if (!canDeleteCircle(activeCircleCount: active.length) ||
            !canTurnOff(active.map(toDomain), id)) {
          throw const LastCircleException();
        }
        final members =
            await (_db.selectOnly(_people)
                  ..addColumns([_people.id])
                  ..where(
                    _people.circleId.equals(id) & _people.deletedAt.isNull(),
                  ))
                .map((r) => r.read(_people.id)!)
                .get();
        if (members.isNotEmpty && moveTo == null) {
          throw const MoveTargetRequiredException();
        }
        final now = _now;
        if (members.isNotEmpty) {
          await (_db.update(_people)..where((p) => p.id.isIn(members))).write(
            PeopleCompanion(circleId: Value(moveTo!), updatedAt: Value(now)),
          );
        }
        await _update(id, CirclesCompanion(deletedAt: Value(now)));
        return CircleDeletion(circleId: id, movedPersonIds: members);
      });

  @override
  Future<void> undoDelete(CircleDeletion deletion) => _db.transaction(() async {
    await _update(
      deletion.circleId,
      const CirclesCompanion(deletedAt: Value(null)),
    );
    if (deletion.movedPersonIds.isNotEmpty) {
      await (_db.update(
        _people,
      )..where((p) => p.id.isIn(deletion.movedPersonIds))).write(
        PeopleCompanion(
          circleId: Value(deletion.circleId),
          updatedAt: Value(_now),
        ),
      );
    }
  });

  Future<List<CircleRow>> _activeCircles() =>
      (_db.select(_circles)..where((c) => c.deletedAt.isNull())).get();

  Future<void> _update(String id, CirclesCompanion changes) =>
      (_db.update(_circles)..where((c) => c.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(_now)),
      );

  /// Row → entity (also read by the F-023 export).
  static Circle toDomain(CircleRow row) => Circle(
    id: row.id,
    name: row.name,
    defaultKey: DefaultCircle.fromKey(row.defaultKey),
    color: CircleColor.values.asNameMap()[row.colorToken] ?? CircleColor.sky,
    sortOrder: row.sortOrder,
    reminderRules: ReminderRules.fromJsonString(row.reminderRules),
    offAt: row.offAt,
    pausedAt: row.pausedAt,
  );
}

import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/goals/domain/goal.dart';
import 'package:kinlines/features/goals/domain/goals_repository.dart';
import 'package:uuid/uuid.dart';

/// drift implementation of [GoalsRepository] (F-008).
class DriftGoalsRepository implements GoalsRepository {
  new(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  static const _circle = 'circle';
  static const _person = 'person';

  Stream<Map<String, CommunicationGoal>> _watch(String ownerType) =>
      (_db.select(_db.communicationGoals)
            ..where((g) => g.ownerType.equals(ownerType)))
          .watch()
          .map((rows) => {for (final r in rows) r.ownerId: _toDomain(r)});

  @override
  Stream<Map<String, CommunicationGoal>> watchCircleGoals() => _watch(_circle);

  @override
  Stream<Map<String, CommunicationGoal>> watchPersonGoals() => _watch(_person);

  @override
  Future<void> setCircleGoal(String circleId, CommunicationGoal goal) =>
      _upsert(_circle, circleId, goal);

  @override
  Future<void> setPersonGoal(String personId, CommunicationGoal? goal) =>
      goal == null
      ? (_db.delete(_db.communicationGoals)..where(
              (g) => g.ownerType.equals(_person) & g.ownerId.equals(personId),
            ))
            .go()
      : _upsert(_person, personId, goal);

  Future<void> _upsert(
    String ownerType,
    String ownerId,
    CommunicationGoal goal,
  ) async {
    final now = _clock.now().toUtc();
    await _db
        .into(_db.communicationGoals)
        .insert(
          CommunicationGoalsCompanion.insert(
            id: const Uuid().v4(),
            ownerType: ownerType,
            ownerId: ownerId,
            cadenceCount: goal.count,
            cadencePeriod: goal.period.key,
            preferredMedia: Value(encodeMedia(goal.preferredMedia)),
            enabled: Value(goal.enabled),
            createdAt: now,
            updatedAt: now,
          ),
          onConflict: DoUpdate(
            (_) => CommunicationGoalsCompanion(
              cadenceCount: Value(goal.count),
              cadencePeriod: Value(goal.period.key),
              preferredMedia: Value(encodeMedia(goal.preferredMedia)),
              enabled: Value(goal.enabled),
              updatedAt: Value(now),
            ),
            target: [
              _db.communicationGoals.ownerType,
              _db.communicationGoals.ownerId,
            ],
          ),
        );
  }

  static CommunicationGoal _toDomain(CommunicationGoalRow r) =>
      CommunicationGoal(
        count: r.cadenceCount,
        period: CadencePeriod.fromKey(r.cadencePeriod),
        preferredMedia: decodeMedia(r.preferredMedia),
        enabled: r.enabled,
      );
}

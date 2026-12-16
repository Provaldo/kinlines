import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/interactions/domain/interaction_rules.dart';
import 'package:kinlines/features/interactions/domain/interactions_repository.dart';
import 'package:uuid/uuid.dart';

/// drift implementation of [InteractionsRepository] (F-005).
class DriftInteractionsRepository implements InteractionsRepository {
  new(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  DateTime get _now => _clock.now().toUtc();

  $InteractionsTable get _items => _db.interactions;

  @override
  Stream<List<Interaction>> watchTimeline(String personId) =>
      (_db.select(_items)
            ..where((i) => i.personId.equals(personId) & i.deletedAt.isNull()))
          .watch()
          .map((rows) => sortTimeline(rows.map(toDomain)));

  @override
  Stream<Map<String, DateTime>> watchLastContacted() {
    final latest = _items.occurredAt.max();
    final query = _db.selectOnly(_items)
      ..addColumns([_items.personId, latest])
      ..where(_items.deletedAt.isNull())
      ..groupBy([_items.personId]);
    return query.watch().map(
      (rows) => {
        for (final r in rows) r.read(_items.personId)!: r.read(latest)!.toUtc(),
      },
    );
  }

  @override
  Stream<Set<String>> watchContactedBetween(DateTime from, DateTime to) {
    final query = _db.selectOnly(_items, distinct: true)
      ..addColumns([_items.personId])
      ..where(
        _items.deletedAt.isNull() &
            _items.occurredAt.isBiggerOrEqualValue(from.toUtc()) &
            _items.occurredAt.isSmallerThanValue(to.toUtc()),
      );
    return query.watch().map(
      (rows) => {for (final r in rows) r.read(_items.personId)!},
    );
  }

  @override
  Future<Interaction> create(String personId, InteractionDraft draft) async {
    final now = _now;
    final row = await _db
        .into(_items)
        .insertReturning(
          InteractionsCompanion.insert(
            id: const Uuid().v4(),
            personId: personId,
            occurredAt: draft.occurredAt.toUtc(),
            medium: draft.medium.key,
            initiatedBy: Value(draft.initiatedBy.name),
            notes: Value(draft.notes),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return toDomain(row);
  }

  @override
  Future<void> update(String id, InteractionDraft draft) => _write(
    id,
    InteractionsCompanion(
      occurredAt: Value(draft.occurredAt.toUtc()),
      medium: Value(draft.medium.key),
      initiatedBy: Value(draft.initiatedBy.name),
      notes: Value(draft.notes),
    ),
  );

  @override
  Future<void> delete(String id) =>
      _write(id, InteractionsCompanion(deletedAt: Value(_now)));

  @override
  Future<void> undoDelete(String id) =>
      _write(id, const InteractionsCompanion(deletedAt: Value(null)));

  Future<void> _write(String id, InteractionsCompanion changes) =>
      (_db.update(_items)..where((i) => i.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(_now)),
      );

  /// Row → entity (also read by the F-023 export).
  static Interaction toDomain(InteractionRow r) => Interaction(
    id: r.id,
    personId: r.personId,
    medium: Medium.fromKey(r.medium),
    occurredAt: r.occurredAt.toUtc(),
    initiatedBy: Initiator.fromName(r.initiatedBy),
    notes: r.notes,
    createdAt: r.createdAt.toUtc(),
  );
}

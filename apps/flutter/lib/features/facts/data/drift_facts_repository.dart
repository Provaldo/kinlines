import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/facts/domain/fact_rules.dart';
import 'package:kinlines/features/facts/domain/facts_repository.dart';
import 'package:uuid/uuid.dart';

/// drift implementation of [FactsRepository] (F-003).
class DriftFactsRepository implements FactsRepository {
  new(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  DateTime get _now => _clock.now().toUtc();

  $FactsTable get _facts => _db.facts;

  @override
  Stream<List<Fact>> watchFacts(String personId) =>
      (_db.select(_facts)
            ..where((f) => f.personId.equals(personId) & f.deletedAt.isNull()))
          .watch()
          .map((rows) => sortFacts(rows.map(toDomain)));

  @override
  Future<Fact> create(String personId, FactDraft draft) async {
    final now = _now;
    final row = await _db
        .into(_facts)
        .insertReturning(
          FactsCompanion.insert(
            id: const Uuid().v4(),
            personId: personId,
            type: draft.type.key,
            title: Value(draft.title),
            body: draft.body,
            pinned: Value(draft.pinned),
            sensitive: Value(draft.sensitive),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return toDomain(row);
  }

  @override
  Future<void> update(String id, FactDraft draft) => _write(
    id,
    FactsCompanion(
      type: Value(draft.type.key),
      title: Value(draft.title),
      body: Value(draft.body),
      pinned: Value(draft.pinned),
      sensitive: Value(draft.sensitive),
    ),
  );

  @override
  Future<void> delete(String id) =>
      _write(id, FactsCompanion(deletedAt: Value(_now)));

  @override
  Future<void> undoDelete(String id) =>
      _write(id, const FactsCompanion(deletedAt: Value(null)));

  Future<void> _write(String id, FactsCompanion changes) =>
      (_db.update(_facts)..where((f) => f.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(_now)),
      );

  /// Row → entity (also read by the F-023 export).
  static Fact toDomain(FactRow r) => Fact(
    id: r.id,
    personId: r.personId,
    type: FactType.fromKey(r.type),
    title: r.title,
    body: r.body,
    pinned: r.pinned,
    sensitive: r.sensitive,
    createdAt: r.createdAt,
  );
}

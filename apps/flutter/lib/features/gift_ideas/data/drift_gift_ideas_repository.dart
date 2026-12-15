import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/gift_ideas/domain/gift_idea.dart';
import 'package:kinlines/features/gift_ideas/domain/gift_ideas_repository.dart';
import 'package:uuid/uuid.dart';

/// drift implementation of [GiftIdeasRepository] (F-022).
class DriftGiftIdeasRepository implements GiftIdeasRepository {
  new(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  DateTime get _now => _clock.now().toUtc();

  $GiftIdeasTable get _ideas => _db.giftIdeas;

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static DateTime _parseDay(String s) {
    final p = s.split('-').map(int.parse).toList();
    return DateTime.utc(p[0], p[1], p[2]);
  }

  @override
  Stream<List<GiftIdea>> watchIdeas(String personId) =>
      (_db.select(_ideas)
            ..where((i) => i.personId.equals(personId) & i.deletedAt.isNull()))
          .watch()
          .map((rows) => [for (final r in rows) _toDomain(r)]);

  @override
  Stream<List<GiftIdea>> watchAll() {
    final query = _db.select(_ideas).join([
      innerJoin(_db.people, _db.people.id.equalsExp(_ideas.personId)),
    ])..where(_ideas.deletedAt.isNull() & _db.people.deletedAt.isNull());
    return query.watch().map(
      (rows) => [for (final r in rows) _toDomain(r.readTable(_ideas))],
    );
  }

  @override
  Future<GiftIdea> create(String personId, String text) async {
    final now = _now;
    final row = await _db
        .into(_ideas)
        .insertReturning(
          GiftIdeasCompanion.insert(
            id: const Uuid().v4(),
            personId: personId,
            body: text,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return _toDomain(row);
  }

  @override
  Future<void> updateText(String id, String text) =>
      _write(id, GiftIdeasCompanion(body: Value(text)));

  @override
  Future<void> setGiven(String id, DateTime? day) => _write(
    id,
    GiftIdeasCompanion(givenOn: Value(day == null ? null : _day(day))),
  );

  @override
  Future<void> delete(String id) =>
      _write(id, GiftIdeasCompanion(deletedAt: Value(_now)));

  @override
  Future<void> undoDelete(String id) =>
      _write(id, const GiftIdeasCompanion(deletedAt: Value(null)));

  Future<void> _write(String id, GiftIdeasCompanion changes) =>
      (_db.update(_ideas)..where((i) => i.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(_now)),
      );

  GiftIdea _toDomain(GiftIdeaRow r) => GiftIdea(
    id: r.id,
    personId: r.personId,
    text: r.body,
    givenOn: r.givenOn == null ? null : _parseDay(r.givenOn!),
    createdAt: r.createdAt,
  );
}

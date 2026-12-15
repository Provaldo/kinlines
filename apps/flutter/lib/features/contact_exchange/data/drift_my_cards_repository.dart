import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/contact_exchange/domain/card_rules.dart';
import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_exchange/domain/my_cards_repository.dart';
import 'package:uuid/uuid.dart';

/// drift implementation of [MyCardsRepository] (F-015).
class DriftMyCardsRepository implements MyCardsRepository {
  new(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  DateTime get _now => _clock.now().toUtc();

  $MyCardsTable get _cards => _db.myCards;

  SimpleSelectStatement<$MyCardsTable, MyCardRow> get _live =>
      _db.select(_cards)..where((c) => c.deletedAt.isNull());

  @override
  Stream<List<MyCard>> watchCards() =>
      (_live..orderBy([
            (c) => OrderingTerm.desc(c.isDefault),
            (c) => OrderingTerm.asc(c.sortOrder),
          ]))
          .watch()
          .map((rows) => rows.map(_toDomain).toList());

  @override
  Future<MyCard> create(MyCardDraft draft) => _db.transaction(() async {
    final existing = await _live.get();
    final now = _now;
    final row = await _db
        .into(_cards)
        .insertReturning(
          MyCardsCompanion.insert(
            id: const Uuid().v4(),
            label: draft.label,
            firstName: draft.firstName,
            lastName: Value(draft.lastName),
            title: Value(draft.title),
            company: Value(draft.company),
            note: Value(draft.note),
            methods: Value(encodeCardMethods(draft.methods)),
            isDefault: Value(existing.isEmpty),
            sortOrder: existing.length,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return _toDomain(row);
  });

  @override
  Future<void> update(String id, MyCardDraft draft) => _write(
    id,
    MyCardsCompanion(
      label: Value(draft.label),
      firstName: Value(draft.firstName),
      lastName: Value(draft.lastName),
      title: Value(draft.title),
      company: Value(draft.company),
      note: Value(draft.note),
      methods: Value(encodeCardMethods(draft.methods)),
    ),
  );

  @override
  Future<void> setDefault(String id) => _db.transaction(() async {
    await (_db.update(_cards)..where((c) => c.isDefault.equals(true))).write(
      MyCardsCompanion(isDefault: const Value(false), updatedAt: Value(_now)),
    );
    await _write(id, const MyCardsCompanion(isDefault: Value(true)));
  });

  @override
  Future<void> delete(String id) => _db.transaction(() async {
    await _write(
      id,
      MyCardsCompanion(deletedAt: Value(_now), isDefault: const Value(false)),
    );
    final rest = await (_live..orderBy([(c) => OrderingTerm.asc(c.sortOrder)]))
        .get();
    if (rest.isNotEmpty && !rest.any((c) => c.isDefault)) {
      await _write(
        rest.first.id,
        const MyCardsCompanion(isDefault: Value(true)),
      );
    }
  });

  Future<void> _write(String id, MyCardsCompanion changes) =>
      (_db.update(_cards)..where((c) => c.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(_now)),
      );

  static MyCard _toDomain(MyCardRow r) => MyCard(
    id: r.id,
    label: r.label,
    firstName: r.firstName,
    lastName: r.lastName,
    title: r.title,
    company: r.company,
    note: r.note,
    methods: decodeCardMethods(r.methods),
    isDefault: r.isDefault,
    sortOrder: r.sortOrder,
  );
}

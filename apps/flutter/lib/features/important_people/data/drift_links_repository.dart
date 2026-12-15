import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/important_people/domain/link_rules.dart';
import 'package:kinlines/features/important_people/domain/links_repository.dart';
import 'package:kinlines/features/important_people/domain/person_link.dart';
import 'package:uuid/uuid.dart';

/// drift implementation of [LinksRepository] (F-003).
class DriftLinksRepository implements LinksRepository {
  new(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  DateTime get _now => _clock.now().toUtc();

  $PersonLinksTable get _links => _db.personLinks;

  /// Non-deleted links touching [personId] whose owner and (if any) related
  /// person are not deleted (BR-LINK-04).
  SimpleSelectStatement<$PersonLinksTable, PersonLinkRow> _touching(
    String personId,
  ) {
    final owner = _db.alias(_db.people, 'owner');
    final related = _db.alias(_db.people, 'related');
    return _db.select(_links)
      ..where(
        (l) =>
            l.deletedAt.isNull() &
            (l.personId.equals(personId) | l.relatedPersonId.equals(personId)) &
            existsQuery(
              _db.selectOnly(owner)
                ..addColumns([owner.id])
                ..where(
                  owner.id.equalsExp(l.personId) & owner.deletedAt.isNull(),
                ),
            ) &
            (l.relatedPersonId.isNull() |
                existsQuery(
                  _db.selectOnly(related)
                    ..addColumns([related.id])
                    ..where(
                      related.id.equalsExp(l.relatedPersonId) &
                          related.deletedAt.isNull(),
                    ),
                )),
      )
      ..orderBy([(l) => OrderingTerm.asc(l.createdAt)]);
  }

  @override
  Stream<List<ImportantPersonEntry>> watchEntries(String personId) {
    // Watch the people table too, so deleting/restoring the other person
    // updates the section.
    return _touching(personId)
        .watch()
        .map((rows) => entriesFor(personId, rows.map(_toDomain)));
  }

  @override
  Future<List<PersonLink>> linksTouching(String personId) async =>
      (await _touching(personId).get()).map(_toDomain).toList();

  @override
  Future<PersonLink> create(String personId, LinkDraft draft) async {
    final now = _now;
    final row = await _db
        .into(_links)
        .insertReturning(
          PersonLinksCompanion.insert(
            id: const Uuid().v4(),
            personId: personId,
            relatedPersonId: Value(draft.relatedPersonId),
            name: Value(draft.name),
            relation: draft.relation.name,
            notes: Value(draft.notes),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return _toDomain(row);
  }

  @override
  Future<void> update(String linkId, LinkDraft draft) => _write(
    linkId,
    PersonLinksCompanion(
      relation: Value(draft.relation.name),
      relatedPersonId: Value(draft.relatedPersonId),
      name: Value(draft.name),
      notes: Value(draft.notes),
    ),
  );

  @override
  Future<void> delete(String linkId) =>
      _write(linkId, PersonLinksCompanion(deletedAt: Value(_now)));

  @override
  Future<void> undoDelete(String linkId) =>
      _write(linkId, const PersonLinksCompanion(deletedAt: Value(null)));

  Future<void> _write(String id, PersonLinksCompanion changes) =>
      (_db.update(_links)..where((l) => l.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(_now)),
      );

  PersonLink _toDomain(PersonLinkRow r) => PersonLink(
    id: r.id,
    personId: r.personId,
    relatedPersonId: r.relatedPersonId,
    name: r.name,
    relation: Relation.fromName(r.relation),
    notes: r.notes,
  );
}

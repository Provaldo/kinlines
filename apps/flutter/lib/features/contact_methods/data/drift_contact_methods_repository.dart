import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/domain/contact_methods_repository.dart';
import 'package:uuid/uuid.dart';

/// drift implementation of [ContactMethodsRepository] (F-010).
class DriftContactMethodsRepository implements ContactMethodsRepository {
  new(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  $ContactMethodsTable get _methods => _db.contactMethods;

  @override
  Stream<List<ContactMethod>> watchMethods(String personId) =>
      (_db.select(_methods)
            ..where((m) => m.personId.equals(personId) & m.deletedAt.isNull()))
          .watch()
          .map((rows) {
            final sorted = [...rows]
              ..sort((a, b) {
                final kind = ContactKind.fromKey(a.kind).index
                    .compareTo(ContactKind.fromKey(b.kind).index);
                if (kind != 0) return kind;
                if (a.isPrimary != b.isPrimary) return a.isPrimary ? -1 : 1;
                return a.createdAt.compareTo(b.createdAt);
              });
            return sorted.map(toDomain).toList();
          });

  @override
  Future<List<ContactMethod>> livingMethods() async {
    final people = _db.people;
    final rows = await (_db.select(_methods).join([
      innerJoin(people, people.id.equalsExp(_methods.personId)),
    ])..where(_methods.deletedAt.isNull() & people.deletedAt.isNull())).get();
    return [for (final r in rows) toDomain(r.readTable(_methods))];
  }

  @override
  Future<void> saveAll(String personId, List<ContactMethodDraft> drafts) =>
      _db.transaction(() async {
        final now = _clock.now().toUtc();
        final keep = {for (final d in drafts) ?d.id};
        await (_db.update(_methods)..where(
              (m) =>
                  m.personId.equals(personId) &
                  m.deletedAt.isNull() &
                  m.id.isNotIn(keep),
            ))
            .write(
              ContactMethodsCompanion(
                deletedAt: Value(now),
                updatedAt: Value(now),
              ),
            );
        for (final (i, d) in drafts.indexed) {
          if (d.id case final String id) {
            await (_db.update(_methods)
                  ..where((m) => m.id.equals(id) & m.personId.equals(personId)))
                .write(
                  ContactMethodsCompanion(
                    kind: Value(d.kind.key),
                    value: Value(d.value),
                    label: Value(d.label),
                    isPrimary: Value(d.isPrimary),
                    updatedAt: Value(now),
                  ),
                );
          } else {
            // Microseconds apart so "oldest first" keeps the form's order.
            final created = now.add(Duration(microseconds: i));
            await _db
                .into(_methods)
                .insert(
                  ContactMethodsCompanion.insert(
                    id: const Uuid().v4(),
                    personId: personId,
                    kind: d.kind.key,
                    value: d.value,
                    label: Value(d.label),
                    isPrimary: Value(d.isPrimary),
                    createdAt: created,
                    updatedAt: created,
                  ),
                );
          }
        }
      });

  /// Row → entity (also read by the F-023 export).
  static ContactMethod toDomain(ContactMethodRow r) => ContactMethod(
    id: r.id,
    personId: r.personId,
    kind: ContactKind.fromKey(r.kind),
    value: r.value,
    label: r.label,
    isPrimary: r.isPrimary,
  );
}

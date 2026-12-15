import 'dart:async';

import 'package:kinlines/features/important_people/domain/link_rules.dart';
import 'package:kinlines/features/important_people/domain/links_repository.dart';
import 'package:kinlines/features/important_people/domain/person_link.dart';

import 'fake_people_repository.dart';

/// In-memory [LinksRepository] for widget tests. Hides links whose people
/// are deleted (BR-LINK-04) using the fake people repository.
class FakeLinksRepository implements LinksRepository {
  new(this._people);

  final FakePeopleRepository _people;
  final _links = <String, PersonLink>{};
  final _deleted = <String>{};
  final _changes = StreamController<void>.broadcast();
  var _seq = 0;

  List<PersonLink> _touching(String personId) {
    final alive = {for (final p in _people.all) p.id};
    return [
      for (final l in _links.values)
        if (!_deleted.contains(l.id) &&
            (l.personId == personId || l.relatedPersonId == personId) &&
            alive.contains(l.personId) &&
            (l.relatedPersonId == null || alive.contains(l.relatedPersonId)))
          l,
    ];
  }

  @override
  Stream<List<ImportantPersonEntry>> watchEntries(String personId) {
    late StreamController<List<ImportantPersonEntry>> out;
    final subs = <StreamSubscription<void>>[];
    void emit() => out.add(entriesFor(personId, _touching(personId)));
    out = StreamController<List<ImportantPersonEntry>>(
      onListen: () {
        emit();
        subs
          ..add(_changes.stream.listen((_) => emit()))
          ..add(_people.changes.listen((_) => emit()));
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
      },
    );
    return out.stream;
  }

  @override
  Future<List<PersonLink>> linksTouching(String personId) async =>
      _touching(personId);

  @override
  Future<PersonLink> create(String personId, LinkDraft d) async {
    final l = PersonLink(
      id: 'link-${_seq++}',
      personId: personId,
      relation: d.relation,
      relatedPersonId: d.relatedPersonId,
      name: d.name,
      notes: d.notes,
    );
    _links[l.id] = l;
    _changes.add(null);
    return l;
  }

  @override
  Future<void> update(String linkId, LinkDraft d) async {
    _links[linkId] = _links[linkId]!.copyWith(
      relation: d.relation,
      relatedPersonId: d.relatedPersonId,
      name: d.name,
      notes: d.notes,
    );
    _changes.add(null);
  }

  @override
  Future<void> delete(String linkId) async {
    _deleted.add(linkId);
    _changes.add(null);
  }

  @override
  Future<void> undoDelete(String linkId) async {
    _deleted.remove(linkId);
    _changes.add(null);
  }
}

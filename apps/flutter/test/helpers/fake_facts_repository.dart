import 'dart:async';

import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/facts/domain/fact_rules.dart';
import 'package:kinlines/features/facts/domain/facts_repository.dart';

/// In-memory [FactsRepository] for widget tests.
class FakeFactsRepository implements FactsRepository {
  final _facts = <String, Fact>{};
  final _deleted = <String>{};
  final _changes = StreamController<void>.broadcast();
  var _seq = 0;
  DateTime now = DateTime.utc(2026, 11, 23);

  List<Fact> of(String personId) => sortFacts(
    _facts.values.where(
      (f) => f.personId == personId && !_deleted.contains(f.id),
    ),
  );

  @override
  Stream<List<Fact>> watchFacts(String personId) async* {
    yield of(personId);
    await for (final _ in _changes.stream) {
      yield of(personId);
    }
  }

  @override
  Future<Fact> create(String personId, FactDraft d) async {
    final f = Fact(
      id: 'fact-${_seq++}',
      personId: personId,
      type: d.type,
      title: d.title,
      body: d.body,
      pinned: d.pinned,
      sensitive: d.sensitive,
      createdAt: now.add(Duration(seconds: _seq)),
    );
    _facts[f.id] = f;
    _changes.add(null);
    return f;
  }

  @override
  Future<void> update(String id, FactDraft d) async {
    _facts[id] = _facts[id]!.copyWith(
      type: d.type,
      title: d.title,
      body: d.body,
      pinned: d.pinned,
      sensitive: d.sensitive,
    );
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    _deleted.add(id);
    _changes.add(null);
  }

  @override
  Future<void> undoDelete(String id) async {
    _deleted.remove(id);
    _changes.add(null);
  }
}

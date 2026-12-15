import 'dart:async';

import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/interactions/domain/interaction_rules.dart';
import 'package:kinlines/features/interactions/domain/interactions_repository.dart';

/// In-memory [InteractionsRepository] for widget tests.
class FakeInteractionsRepository implements InteractionsRepository {
  final _items = <String, Interaction>{};
  final _deleted = <String>{};
  final _changes = StreamController<void>.broadcast();
  var _seq = 0;

  List<Interaction> of(String personId) => sortTimeline(
    _items.values.where(
      (i) => i.personId == personId && !_deleted.contains(i.id),
    ),
  );

  Map<String, DateTime> _last() {
    final map = <String, DateTime>{};
    for (final i in _items.values) {
      if (_deleted.contains(i.id)) continue;
      final cur = map[i.personId];
      if (cur == null || i.occurredAt.isAfter(cur)) {
        map[i.personId] = i.occurredAt;
      }
    }
    return map;
  }

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  @override
  Stream<List<Interaction>> watchTimeline(String personId) =>
      _watch(() => of(personId));

  @override
  Stream<Map<String, DateTime>> watchLastContacted() => _watch(_last);

  @override
  Stream<Set<String>> watchContactedBetween(DateTime from, DateTime to) =>
      _watch(
        () => {
          for (final i in _items.values)
            if (!_deleted.contains(i.id) &&
                !i.occurredAt.isBefore(from.toUtc()) &&
                i.occurredAt.isBefore(to.toUtc()))
              i.personId,
        },
      );

  @override
  Future<Interaction> create(String personId, InteractionDraft d) async {
    final i = Interaction(
      id: 'interaction-${_seq++}',
      personId: personId,
      medium: d.medium,
      occurredAt: d.occurredAt.toUtc(),
      initiatedBy: d.initiatedBy,
      notes: d.notes,
      createdAt: DateTime.utc(2026).add(Duration(seconds: _seq)),
    );
    _items[i.id] = i;
    _changes.add(null);
    return i;
  }

  @override
  Future<void> update(String id, InteractionDraft d) async {
    _items[id] = _items[id]!.copyWith(
      medium: d.medium,
      occurredAt: d.occurredAt.toUtc(),
      initiatedBy: d.initiatedBy,
      notes: d.notes,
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

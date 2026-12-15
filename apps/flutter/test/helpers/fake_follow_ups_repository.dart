import 'dart:async';

import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/domain/follow_ups_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';

import 'fake_people_repository.dart';

/// In-memory [FollowUpsRepository] for widget tests.
class FakeFollowUpsRepository implements FollowUpsRepository {
  new(this._people);

  final FakePeopleRepository _people;
  final _items = <String, FollowUp>{};
  final _changes = StreamController<void>.broadcast();
  var _seq = 0;

  FollowUp byId(String id) => _items[id]!;

  List<FollowUp> get all => _items.values.toList();

  List<FollowUp> openOf(String personId) =>
      [
        for (final f in _items.values)
          if (f.personId == personId && f.isOpen) f,
      ]..sort((a, b) {
        final byDay = a.dueDate.compareTo(b.dueDate);
        return byDay != 0 ? byDay : a.createdAt.compareTo(b.createdAt);
      });

  List<(FollowUp, Person)> _active() {
    final people = {
      for (final p in _people.all)
        if (!p.isArchived) p.id: p,
    };
    return [
      for (final f in _items.values)
        if (f.isOpen && people.containsKey(f.personId))
          (f, people[f.personId]!),
    ];
  }

  Stream<T> _watch<T>(T Function() read, {bool people = false}) {
    late StreamController<T> out;
    final subs = <StreamSubscription<void>>[];
    out = StreamController<T>(
      onListen: () {
        out.add(read());
        subs.add(_changes.stream.listen((_) => out.add(read())));
        if (people) subs.add(_people.changes.listen((_) => out.add(read())));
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
  Stream<List<FollowUp>> watchOpen(String personId) =>
      _watch(() => openOf(personId));

  @override
  Stream<List<(FollowUp, Person)>> watchOpenActive() =>
      _watch(_active, people: true);

  @override
  Future<FollowUp> create(String personId, FollowUpDraft d) async {
    final f = FollowUp(
      id: 'follow-up-${_seq++}',
      personId: personId,
      dueDate: d.dueDate,
      topics: d.topics,
      notify: d.notify,
      dueTime: d.dueTime,
      origin: d.origin,
      createdAt: DateTime.utc(2026).add(Duration(seconds: _seq)),
    );
    _items[f.id] = f;
    _changes.add(null);
    return f;
  }

  @override
  Future<void> update(String id, FollowUpDraft d) async {
    _items[id] = _items[id]!.copyWith(
      dueDate: d.dueDate,
      topics: d.topics,
      notify: d.notify,
      dueTime: d.dueTime,
    );
    _changes.add(null);
  }

  @override
  Future<void> setStatus(
    String id,
    FollowUpStatus status, {
    String? completedBy,
  }) async {
    _items[id] = _items[id]!.copyWith(
      status: status,
      completedByInteractionId: completedBy,
    );
    _changes.add(null);
  }

  @override
  Future<void> reopen(String id) async {
    _items[id] = _items[id]!.copyWith(
      status: FollowUpStatus.open,
      completedByInteractionId: null,
    );
    _changes.add(null);
  }
}

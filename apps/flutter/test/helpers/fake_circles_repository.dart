import 'dart:async';

import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/domain/circle_rules.dart';
import 'package:kinlines/features/circles/domain/circles_repository.dart';
import 'package:kinlines/features/reminders/domain/reminder_rules.dart';

/// In-memory [CirclesRepository] for widget tests (testing-strategy.md:
/// prefer fakes). Starts with the 7 default circles, like a fresh install.
class FakeCirclesRepository implements CirclesRepository {
  new({bool seedDefaults = true}) {
    if (seedDefaults) {
      for (final (i, d) in DefaultCircle.values.indexed) {
        _circles.add(
          Circle(id: d.key, defaultKey: d, color: d.color, sortOrder: i),
        );
      }
    }
  }

  final _circles = <Circle>[];

  Circle? byId(String id) => _circles.where((c) => c.id == id).firstOrNull;
  final _deleted = <String>{};

  /// personId → circleId
  final people = <String, String>{};
  final _changes = StreamController<void>.broadcast();
  var _seq = 0;

  void addPeople(String circleId, int count) {
    for (var i = 0; i < count; i++) {
      people['person-${_seq++}'] = circleId;
    }
    _changes.add(null);
  }

  List<Circle> get active =>
      _circles.where((c) => !_deleted.contains(c.id)).toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  List<CircleWithCount> _snapshot() => [
    for (final c in active)
      CircleWithCount(
        circle: c,
        peopleCount: people.values.where((id) => id == c.id).length,
      ),
  ];

  @override
  Stream<List<CircleWithCount>> watchCircles() async* {
    yield _snapshot();
    await for (final _ in _changes.stream) {
      yield _snapshot();
    }
  }

  void _replace(String id, Circle Function(Circle) change) {
    final i = _circles.indexWhere((c) => c.id == id);
    _circles[i] = change(_circles[i]);
    _changes.add(null);
  }

  @override
  Future<Circle> create({
    required String name,
    required CircleColor color,
  }) async {
    final circle = Circle(
      id: 'custom-${_seq++}',
      name: name,
      color: color,
      sortOrder: nextSortOrder(active),
    );
    _circles.add(circle);
    _changes.add(null);
    return circle;
  }

  @override
  Future<void> rename(String id, String name) async =>
      _replace(id, (c) => c.copyWith(name: name));

  @override
  Future<void> recolor(String id, CircleColor color) async =>
      _replace(id, (c) => c.copyWith(color: color));

  @override
  Future<void> setOff(String id, {required bool off}) async {
    if (off && !canTurnOff(active, id)) throw const LastCircleException();
    _replace(id, (c) => c.copyWith(offAt: off ? DateTime.utc(2027) : null));
  }

  @override
  Future<void> setPaused(String id, {required bool paused}) async => _replace(
    id,
    (c) => c.copyWith(pausedAt: paused ? DateTime.utc(2027) : null),
  );

  @override
  Future<void> setReminderRules(String id, ReminderRules rules) async =>
      _replace(id, (c) => c.copyWith(reminderRules: rules));

  @override
  Future<void> reorder(List<String> orderedIds) async {
    for (final (i, id) in orderedIds.indexed) {
      final idx = _circles.indexWhere((c) => c.id == id);
      _circles[idx] = _circles[idx].copyWith(sortOrder: i);
    }
    _changes.add(null);
  }

  @override
  Future<CircleDeletion> delete(String id, {String? moveTo}) async {
    if (!canDeleteCircle(activeCircleCount: active.length) ||
        !canTurnOff(active, id)) {
      throw const LastCircleException();
    }
    final members = [
      for (final e in people.entries)
        if (e.value == id) e.key,
    ];
    if (members.isNotEmpty && moveTo == null) {
      throw const MoveTargetRequiredException();
    }
    for (final p in members) {
      people[p] = moveTo!;
    }
    _deleted.add(id);
    _changes.add(null);
    return CircleDeletion(circleId: id, movedPersonIds: members);
  }

  @override
  Future<void> undoDelete(CircleDeletion deletion) async {
    _deleted.remove(deletion.circleId);
    for (final p in deletion.movedPersonIds) {
      people[p] = deletion.circleId;
    }
    _changes.add(null);
  }
}

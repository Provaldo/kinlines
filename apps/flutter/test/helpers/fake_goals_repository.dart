import 'dart:async';

import 'package:kinlines/features/goals/domain/goal.dart';
import 'package:kinlines/features/goals/domain/goal_rules.dart';
import 'package:kinlines/features/goals/domain/goals_repository.dart';

/// In-memory [GoalsRepository]. Starts with the default goals of the default
/// circles (ids = their keys, like `FakeCirclesRepository`).
class FakeGoalsRepository implements GoalsRepository {
  new({bool seedDefaults = true}) {
    if (seedDefaults) {
      for (final MapEntry(:key, :value) in defaultGoals.entries) {
        circles[key.key] = value;
      }
    }
  }

  final circles = <String, CommunicationGoal>{};
  final people = <String, CommunicationGoal>{};
  final _changes = StreamController<void>.broadcast();

  Stream<Map<String, CommunicationGoal>> _watch(
    Map<String, CommunicationGoal> source,
  ) async* {
    yield Map.of(source);
    await for (final _ in _changes.stream) {
      yield Map.of(source);
    }
  }

  @override
  Stream<Map<String, CommunicationGoal>> watchCircleGoals() => _watch(circles);

  @override
  Stream<Map<String, CommunicationGoal>> watchPersonGoals() => _watch(people);

  @override
  Future<void> setCircleGoal(String circleId, CommunicationGoal goal) async {
    circles[circleId] = goal;
    _changes.add(null);
  }

  @override
  Future<void> setPersonGoal(String personId, CommunicationGoal? goal) async {
    if (goal == null) {
      people.remove(personId);
    } else {
      people[personId] = goal;
    }
    _changes.add(null);
  }
}

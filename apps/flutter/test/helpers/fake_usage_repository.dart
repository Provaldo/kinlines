import 'dart:async';

import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/domain/usage_repository.dart';

/// In-memory [UsageRepository] (F-017).
class FakeUsageRepository implements UsageRepository {
  var _state = const UsageState();
  final _changes = StreamController<void>.broadcast();

  UsageState get state => _state;

  /// Today's total for [key] (all days).
  int total(UsageKey key) => _state.counts
      .where((c) => c.key == key)
      .fold(0, (sum, c) => sum + c.count);

  void seed(List<UsageCount> counts, {required DateTime since}) {
    _state = _state.copyWith(counts: counts, since: since);
    _changes.add(null);
  }

  @override
  Stream<UsageState> watch() async* {
    yield _state;
    await for (final _ in _changes.stream) {
      yield _state;
    }
  }

  @override
  Future<void> increment(UsageKey key, DateTime day) async {
    if (!_state.enabled) return;
    final counts = [..._state.counts];
    final i = counts.indexWhere((c) => c.key == key && c.day == day);
    if (i < 0) {
      counts.add(UsageCount(day: day, key: key, count: 1));
    } else {
      counts[i] = counts[i].copyWith(count: counts[i].count + 1);
    }
    _state = _state.copyWith(counts: counts, since: _state.since ?? day);
    _changes.add(null);
  }

  @override
  Future<void> setEnabled({required bool enabled}) async {
    _state = _state.copyWith(enabled: enabled);
    _changes.add(null);
  }

  @override
  Future<void> inviteLater(DateTime today) async {
    _state = _state.copyWith(inviteLater: today);
    _changes.add(null);
  }

  @override
  Future<String> reportId() async => 'report-1';

  @override
  Future<void> inviteNever() async {
    _state = _state.copyWith(inviteNever: true);
    _changes.add(null);
  }

  @override
  Future<void> reset(DateTime today) async {
    _state = _state.copyWith(counts: const [], since: today);
    _changes.add(null);
  }
}

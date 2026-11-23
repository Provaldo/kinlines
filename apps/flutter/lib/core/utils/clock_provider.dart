import 'dart:async';

import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'clock_provider.g.dart';

/// The only source of "now" for domain/data code. Override in tests with
/// `clockProvider.overrideWithValue(Clock.fixed(...))`.
@Riverpod(keepAlive: true)
Clock clock(Ref ref) => const Clock();

/// Today's local calendar day as a UTC-midnight value, from [clockProvider].
/// Recomputes at the next local midnight, so open screens (and the reminder
/// sync) don't go stale.
@Riverpod(keepAlive: true)
DateTime today(Ref ref) {
  final now = ref.watch(clockProvider).now();
  final midnight = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(midnight.difference(now), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return DateTime.utc(now.year, now.month, now.day);
}

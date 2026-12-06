import 'dart:async';

import 'package:circles/core/logging/app_logger.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/usage/data/usage_providers.dart';
import 'package:circles/features/usage/domain/usage.dart';
import 'package:circles/features/usage/domain/usage_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'usage_controller.g.dart';

/// Your usage (F-017). Reactive.
@riverpod
Stream<UsageState> usageState(Ref ref) =>
    ref.watch(usageRepositoryProvider).watch();

/// Your usage actions (F-017, BR-USAGE-04).
@Riverpod(keepAlive: true)
class UsageController extends _$UsageController {
  @override
  void build() {}

  Future<void> setEnabled({required bool enabled}) =>
      ref.read(usageRepositoryProvider).setEnabled(enabled: enabled);

  Future<void> reset() =>
      ref.read(usageRepositoryProvider).reset(ref.read(todayProvider));
}

/// BR-USAGE-01: counts [key] today. Never throws and never waits: counting
/// must not get in the way of what the user is doing.
void _count(
  UsageRepository Function() repo,
  DateTime Function() today,
  UsageKey key,
) {
  void failed(Object e) => AppLogger.error('usage: count failed', error: e);
  try {
    unawaited(repo().increment(key, today()).catchError(failed));
  } on Object catch (e) {
    failed(e);
  }
}

/// F-017 counting from controllers.
extension CountUsage on Ref {
  void countUsage(UsageKey key) => _count(
    () => read(usageRepositoryProvider),
    () => read(todayProvider),
    key,
  );
}

/// F-017 counting from widgets.
extension CountUsageFromWidget on WidgetRef {
  void countUsage(UsageKey key) => _count(
    () => read(usageRepositoryProvider),
    () => read(todayProvider),
    key,
  );
}

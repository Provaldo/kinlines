import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/circles/presentation/circles_controller.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/presentation/people_controller.dart';
import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
import 'package:kinlines/features/usage/data/usage_providers.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/domain/usage_repository.dart';
import 'package:kinlines/features/usage/domain/usage_rules.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'usage_controller.g.dart';

/// Your usage (F-017). Reactive.
@riverpod
Stream<UsageState> usageState(Ref ref) =>
    ref.watch(usageRepositoryProvider).watch();

/// BR-USAGE-06: whether Reach out shows the invitation to share.
@riverpod
bool showUsageInvitation(Ref ref) {
  final state = ref.watch(usageStateProvider).value;
  return state != null && showUsageInvite(state, ref.watch(todayProvider));
}

/// How much is in the app, as numbers only (F-017: in the shared summary).
typedef UsageSizes = ({int people, int circles, int followUps});

@riverpod
UsageSizes usageSizes(Ref ref) => (
  people: ref.watch(peopleFilterCountsProvider)[const PeopleFilter.all()] ?? 0,
  circles: ref.watch(circlesProvider).value?.length ?? 0,
  followUps: ref.watch(activeFollowUpsForRemindersProvider).value?.length ?? 0,
);

/// Your usage actions (F-017, BR-USAGE-04, BR-USAGE-06).
@Riverpod(keepAlive: true)
class UsageController extends _$UsageController {
  @override
  void build() {}

  Future<void> setEnabled({required bool enabled}) =>
      ref.read(usageRepositoryProvider).setEnabled(enabled: enabled);

  Future<void> reset() =>
      ref.read(usageRepositoryProvider).reset(ref.read(todayProvider));

  /// "Not now" on the invitation.
  Future<void> inviteLater() =>
      ref.read(usageRepositoryProvider).inviteLater(ref.read(todayProvider));

  /// "Don't ask again", or after sharing.
  Future<void> inviteNever() => ref.read(usageRepositoryProvider).inviteNever();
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

import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/follow_ups/data/drift_follow_ups_repository.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up_rules.dart';
import 'package:kinlines/features/follow_ups/domain/follow_ups_repository.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'follow_ups_controller.g.dart';

@Riverpod(keepAlive: true)
FollowUpsRepository followUpsRepository(Ref ref) => DriftFollowUpsRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
);

/// A person's open follow-ups, earliest first.
@riverpod
Stream<List<FollowUp>> openFollowUps(Ref ref, String personId) =>
    ref.watch(followUpsRepositoryProvider).watchOpen(personId);

/// Follow-up actions (F-006). Drafts must be validated with
/// `validateFollowUp`.
@Riverpod(keepAlive: true)
class FollowUpsController extends _$FollowUpsController {
  @override
  void build() {}

  FollowUpsRepository get _repo => ref.read(followUpsRepositoryProvider);

  Future<FollowUp> create(String personId, FollowUpDraft draft) {
    ref.countUsage(UsageKey.followUpAdded);
    return _repo.create(personId, draft);
  }

  Future<void> update(String id, FollowUpDraft draft) =>
      _repo.update(id, draft);

  Future<void> done(String id) {
    ref.countUsage(UsageKey.followUpDone);
    return _repo.setStatus(id, FollowUpStatus.done);
  }

  Future<void> dismiss(String id) =>
      _repo.setStatus(id, FollowUpStatus.dismissed);

  Future<void> reopen(String id) => _repo.reopen(id);

  /// BR-REM-04: the person's follow-ups that logging would complete.
  Future<List<FollowUp>> dueOnContact(String personId) async {
    final now = ref.read(clockProvider).now();
    return dueForCompletion(
      await _repo.watchOpen(personId).first,
      personId,
      DateTime.utc(now.year, now.month, now.day),
    );
  }

  /// BR-REM-04: marks [followUps] done by [interactionId].
  Future<void> completeOnContact(
    List<FollowUp> followUps,
    String interactionId,
  ) async {
    for (final f in followUps) {
      await _repo.setStatus(
        f.id,
        FollowUpStatus.done,
        completedBy: interactionId,
      );
    }
  }
}

import 'package:circles/core/database/database_providers.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/dates/data/drift_dates_repository.dart';
import 'package:circles/features/dates/domain/date_rules.dart';
import 'package:circles/features/dates/domain/dates_repository.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/people/domain/person_rules.dart';
import 'package:circles/features/usage/domain/usage.dart';
import 'package:circles/features/usage/presentation/usage_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dates_controller.g.dart';

@Riverpod(keepAlive: true)
DatesRepository datesRepository(Ref ref) => DriftDatesRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
);

/// A person's dates, by month and day.
@riverpod
Stream<List<ImportantDate>> dates(Ref ref, String personId) =>
    ref.watch(datesRepositoryProvider).watchDates(personId);

/// The Upcoming tab (BR-DATE-05).
@riverpod
Stream<List<UpcomingItem>> upcomingDates(Ref ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(datesRepositoryProvider)
      .watchActiveDates()
      .map(
        (pairs) => upcoming([
          for (final (date, person) in pairs) (date, displayLabel(person)),
        ], today),
      );
}

/// Date actions (F-004). Drafts must be validated with `validateDate`.
@Riverpod(keepAlive: true)
class DatesController extends _$DatesController {
  @override
  void build() {}

  DatesRepository get _repo => ref.read(datesRepositoryProvider);

  Future<void> create(String personId, DateDraft draft) {
    ref.countUsage(UsageKey.dateAdded);
    return _repo.create(personId, draft);
  }

  Future<void> update(String id, DateDraft draft) => _repo.update(id, draft);

  Future<void> delete(String id) => _repo.delete(id);

  Future<void> undoDelete(String id) => _repo.undoDelete(id);
}

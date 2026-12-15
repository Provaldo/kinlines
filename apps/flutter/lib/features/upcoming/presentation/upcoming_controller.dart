import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/dates/presentation/dates_controller.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up_rules.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';
import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
import 'package:kinlines/features/upcoming/domain/upcoming.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'upcoming_controller.g.dart';

/// The Upcoming list (F-021, BR-UP-01): from tomorrow, one row per person
/// per day.
@riverpod
Stream<List<AgendaRow>> agendaRowsList(Ref ref) async* {
  final today = ref.watch(todayProvider);
  final dates = await ref.watch(upcomingDatesProvider.future);
  yield* ref
      .watch(followUpsRepositoryProvider)
      .watchOpenActive()
      .map(
        (pairs) => agendaRows(
          agenda(
            dates: dates,
            followUps: [for (final (f, p) in pairs) (f, displayLabel(p))],
            today: today,
          ),
        ),
      );
}

/// One month of the calendar (BR-UP-02): each day's items, from today on.
@riverpod
Future<Map<DateTime, List<AgendaEntry>>> upcomingMonth(
  Ref ref,
  DateTime month,
) async {
  final dates = await ref.watch(activeDatesForRemindersProvider.future);
  final followUps = await ref.watch(activeFollowUpsForRemindersProvider.future);
  return calendarMonth(
    month: month,
    dates: [for (final (d, p) in dates) (d, displayLabel(p))],
    followUps: [for (final (f, p) in followUps) (f, displayLabel(p))],
    today: ref.watch(todayProvider),
  );
}

/// Upcoming's view (F-021): true = calendar (the default).
@riverpod
Stream<bool> upcomingCalendar(Ref ref) =>
    ref.watch(settingsRepositoryProvider).watchUpcomingCalendar();

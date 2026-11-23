import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/dates/presentation/dates_controller.dart';
import 'package:circles/features/follow_ups/domain/follow_up_rules.dart';
import 'package:circles/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:circles/features/people/domain/person_rules.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'upcoming_controller.g.dart';

/// The Upcoming tab: dates (F-004) merged with follow-ups (F-006), BR-FU-03.
@riverpod
Stream<List<AgendaEntry>> agendaEntries(Ref ref) async* {
  final today = ref.watch(todayProvider);
  final dates = await ref.watch(upcomingDatesProvider.future);
  yield* ref
      .watch(followUpsRepositoryProvider)
      .watchOpenActive()
      .map(
        (pairs) => agenda(
          dates: dates,
          followUps: [for (final (f, p) in pairs) (f, displayLabel(p))],
          today: today,
        ),
      );
}

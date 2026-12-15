import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up_rules.dart';
import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
import 'package:kinlines/features/upcoming/presentation/upcoming_add_sheet.dart';
import 'package:kinlines/features/upcoming/presentation/upcoming_calendar.dart';
import 'package:kinlines/features/upcoming/presentation/upcoming_controller.dart';
import 'package:kinlines/features/upcoming/presentation/upcoming_row.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:kinlines/features/weekly_plan/presentation/weekly_plan_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Upcoming tab, "plan ahead" (F-021): a month calendar (default) or a list
/// from tomorrow, "Plan your week" and "+ Add a reconnect".
/// Test id: `screen-upcoming`.
class UpcomingScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<UpcomingScreen> createState() => _UpcomingScreenState();
}

class _UpcomingScreenState extends ConsumerState<UpcomingScreen> {
  late DateTime _selected = ref.read(todayProvider);
  late DateTime _month = DateTime.utc(_selected.year, _selected.month);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final view = ref.watch(upcomingCalendarProvider);
    final calendar = view.value ?? true;
    final planOn =
        ref.watch(weeklyPlanSettingsProvider).value?.enabled ?? false;

    return TestId(
      'screen-upcoming',
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.upcoming_title),
          actions: [
            TestId(
              'btn-upcoming-view',
              child: IconButton(
                tooltip: calendar
                    ? l10n.upcoming_viewList
                    : l10n.upcoming_viewCalendar,
                icon: Icon(
                  calendar
                      ? Icons.view_agenda_outlined
                      : Icons.calendar_month_outlined,
                  semanticLabel: calendar
                      ? l10n.upcoming_viewList
                      : l10n.upcoming_viewCalendar,
                ),
                onPressed: () {
                  ref.countUsage(UsageKey.settingUpcomingView);
                  unawaited(
                    ref
                        .read(settingsRepositoryProvider)
                        .saveUpcomingCalendar(calendar: !calendar),
                  );
                },
              ),
            ),
          ],
        ),
        floatingActionButton: TestId(
          'btn-upcoming-add',
          child: FloatingActionButton(
            tooltip: l10n.upcoming_add,
            // F-021 change 1: asks what to add first.
            onPressed: () =>
                showUpcomingAdd(context, day: calendar ? _selected : null),
            child: Icon(Icons.add_rounded, semanticLabel: l10n.upcoming_add),
          ),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (planOn)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  child: AppButton(
                    testId: 'btn-upcoming-plan',
                    label: l10n.reachOut_planLink,
                    icon: Icons.event_note_rounded,
                    variant: AppButtonVariant.text,
                    onPressed: () => context.goNamed(RouteNames.weeklyPlan),
                  ),
                ),
              ),
            Expanded(
              child: TestId(
                'upcoming-content',
                // Nothing until the saved view is read: no calendar
                // flashing before the list (F-021 AC1).
                child: !view.hasValue
                    ? const SizedBox.shrink()
                    : calendar
                    ? UpcomingCalendar(
                        month: _month,
                        selected: _selected,
                        onMonth: (m) => setState(() => _month = m),
                        onSelect: (d) => setState(() => _selected = d),
                      )
                    : const _ListView(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListView extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return switch (ref.watch(agendaRowsListProvider)) {
      AsyncData(:final value) when value.isEmpty => EmptyState(
        testId: 'empty-upcoming',
        icon: Icons.event_available_outlined,
        title: l10n.upcoming_empty,
        message: l10n.upcoming_emptyMessage,
      ),
      AsyncData(:final value) => ListView(
        // Room for the "+" button over the last card.
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.xxxl + AppSizes.touchTarget,
        ),
        children: [
          for (final (i, row) in value.indexed) ...[
            if (i == 0 || value[i - 1].group != row.group)
              SectionHeader(switch (row.group) {
                AgendaGroup.thisWeek => l10n.upcoming_thisWeek,
                AgendaGroup.later => l10n.upcoming_later,
              }),
            UpcomingRowCard(row: row),
          ],
        ],
      ),
      AsyncError() => Center(child: Text(l10n.common_error)),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

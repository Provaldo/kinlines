import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/router/route_names.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/circles/presentation/circle_presentation.dart';
import 'package:circles/features/circles/presentation/circles_controller.dart';
import 'package:circles/features/dates/presentation/date_presentation.dart';
import 'package:circles/features/follow_ups/domain/follow_up_rules.dart';
import 'package:circles/features/follow_ups/presentation/follow_up_presentation.dart';
import 'package:circles/features/follow_ups/presentation/reschedule_sheet.dart';
import 'package:circles/features/people/presentation/people_controller.dart';
import 'package:circles/features/upcoming/presentation/upcoming_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Upcoming tab: overdue follow-ups, then dates and follow-ups in the next
/// 60 days (F-004, F-006). Test id: `screen-upcoming`.
class UpcomingScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final entries = ref.watch(agendaEntriesProvider);

    return TestId(
      'screen-upcoming',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.upcoming_title)),
        body: switch (entries) {
          AsyncData(:final value) when value.isEmpty => EmptyState(
            testId: 'empty-upcoming',
            icon: Icons.event_available_outlined,
            title: l10n.upcoming_empty,
            message: l10n.upcoming_emptyMessage,
          ),
          AsyncData(:final value) => _AgendaList(entries: value),
          AsyncError() => Center(child: Text(l10n.common_error)),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _AgendaList extends StatelessWidget {
  const new({required this.entries});

  final List<AgendaEntry> entries;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rows = <Object>[];
    AgendaGroup? current;
    for (final e in entries) {
      if (e.group != current) {
        current = e.group;
        rows.add(switch (e.group) {
          AgendaGroup.overdue => l10n.upcoming_overdue,
          AgendaGroup.today => l10n.upcoming_today,
          AgendaGroup.thisWeek => l10n.upcoming_thisWeek,
          AgendaGroup.later => l10n.upcoming_later,
        });
      }
      rows.add(e);
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      itemCount: rows.length,
      itemBuilder: (context, index) => switch (rows[index]) {
        final String header => SectionHeader(header),
        final AgendaEntry entry => _AgendaRow(entry: entry),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

/// A plain row, not ListTile: ListTile's trailing slot clipped the two-line
/// date at 200% text (ADR-0013).
class _AgendaRow extends ConsumerWidget {
  const new({required this.entry});

  final AgendaEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final (
      personId,
      testId,
      what,
      trailingTop,
      trailingBottom,
    ) = switch (entry) {
      AgendaDate(:final item) => (
        item.date.personId,
        'upcoming-${item.date.id}',
        [
          context.dateTitle(item.date),
          ?context.yearsText(item.date, item.years),
        ].join(' · '),
        context.occurrenceText(item.occurrence),
        context.countdown(item.daysUntil),
      ),
      AgendaFollowUp(:final followUp) => (
        followUp.personId,
        'upcoming-follow-up-${followUp.id}',
        [context.l10n.followUp_label, ?followUp.topics].join(' · '),
        context.followUpWhenText(followUp, today),
        null,
      ),
    };
    final person = ref.watch(personProvider(personId)).value;
    final circle = ref
        .watch(circlesProvider)
        .value
        ?.map((c) => c.circle)
        .where((c) => c.id == person?.circleId)
        .firstOrNull;
    final text = Theme.of(context).textTheme;
    final overdue = entry.group == AgendaGroup.overdue;

    return TestId(
      testId,
      child: InkWell(
        onTap: () => context.go('${RoutePaths.people}/$personId'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              PersonAvatar(
                testId: '$testId-avatar',
                name: entry.label,
                hue: circle == null ? null : accentOf(circle.color),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.label, style: text.titleMedium),
                    Text(
                      what,
                      style: text.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              // Flexible: at 200% text the day wraps instead of pushing the
              // Reschedule button off the row (ADR-0013).
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (overdue) ...[
                          Icon(
                            Icons.running_with_errors_rounded,
                            size: AppSizes.iconSm,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                        ],
                        Flexible(
                          child: Text(
                            trailingTop,
                            style: text.titleSmall,
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                    if (trailingBottom != null)
                      Text(
                        trailingBottom,
                        style: text.bodySmall,
                        textAlign: TextAlign.end,
                      ),
                  ],
                ),
              ),
              if (entry case AgendaFollowUp(:final followUp))
                TestId(
                  'btn-reschedule-${followUp.id}',
                  child: IconButton(
                    tooltip: context.l10n.followUp_reschedule,
                    icon: const Icon(Icons.update_rounded),
                    onPressed: () => rescheduleFollowUp(context, ref, followUp),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

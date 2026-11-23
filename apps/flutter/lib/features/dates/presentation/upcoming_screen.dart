import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/router/route_names.dart';
import 'package:circles/features/circles/presentation/circle_presentation.dart';
import 'package:circles/features/circles/presentation/circles_controller.dart';
import 'package:circles/features/dates/domain/date_rules.dart';
import 'package:circles/features/dates/presentation/date_presentation.dart';
import 'package:circles/features/dates/presentation/dates_controller.dart';
import 'package:circles/features/people/presentation/people_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Upcoming tab (F-004): important dates in the next 60 days, grouped
/// Today / This week / Later. Test id: `screen-upcoming`.
class UpcomingScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final items = ref.watch(upcomingDatesProvider);

    return TestId(
      'screen-upcoming',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.upcoming_title)),
        body: switch (items) {
          AsyncData(:final value) when value.isEmpty => EmptyState(
            testId: 'empty-upcoming',
            icon: Icons.event_available_outlined,
            title: l10n.upcoming_empty,
            message: l10n.upcoming_emptyMessage,
          ),
          AsyncData(:final value) => _UpcomingList(items: value),
          AsyncError() => Center(child: Text(l10n.common_error)),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _UpcomingList extends StatelessWidget {
  const new({required this.items});

  final List<UpcomingItem> items;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rows = <Object>[];
    UpcomingGroup? current;
    for (final i in items) {
      if (i.group != current) {
        current = i.group;
        rows.add(switch (i.group) {
          UpcomingGroup.today => l10n.upcoming_today,
          UpcomingGroup.thisWeek => l10n.upcoming_thisWeek,
          UpcomingGroup.later => l10n.upcoming_later,
        });
      }
      rows.add(i);
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      itemCount: rows.length,
      itemBuilder: (context, index) => switch (rows[index]) {
        final String header => SectionHeader(header),
        final UpcomingItem item => _UpcomingRow(item: item),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _UpcomingRow extends ConsumerWidget {
  const new({required this.item});

  final UpcomingItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final person = ref.watch(personProvider(item.date.personId)).value;
    final circle = ref
        .watch(circlesProvider)
        .value
        ?.map((c) => c.circle)
        .where((c) => c.id == person?.circleId)
        .firstOrNull;
    final text = Theme.of(context).textTheme;
    final what = [
      context.dateTitle(item.date),
      ?context.yearsText(item.date, item.years),
    ].join(' · ');

    // A plain row instead of ListTile: ListTile's trailing slot has a fixed
    // height and clipped the two-line date at 200% text (ADR-0013).
    return TestId(
      'upcoming-${item.date.id}',
      child: InkWell(
        onTap: () => context.go('${RoutePaths.people}/${item.date.personId}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              PersonAvatar(
                testId: 'upcoming-avatar-${item.date.id}',
                name: item.label,
                hue: circle == null ? null : accentOf(circle.color),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.label, style: text.titleMedium),
                    Text(what, style: text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    context.occurrenceText(item.occurrence),
                    style: text.titleSmall,
                  ),
                  Text(
                    context.countdown(item.daysUntil),
                    style: text.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

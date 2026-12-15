import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/circles/presentation/circle_presentation.dart';
import 'package:kinlines/features/circles/presentation/circles_controller.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/dates/presentation/date_presentation.dart';
import 'package:kinlines/features/dates/presentation/dates_controller.dart';
import 'package:kinlines/features/dates/presentation/dates_section.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up_rules.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_up_presentation.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_up_sheet.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:kinlines/features/follow_ups/presentation/reschedule_sheet.dart';
import 'package:kinlines/features/gift_ideas/presentation/gift_ideas_controller.dart';
import 'package:kinlines/features/people/presentation/people_controller.dart';
import 'package:kinlines/features/people/presentation/person_row_header.dart';
import 'package:kinlines/features/upcoming/domain/upcoming.dart';
import 'package:material_ui/material_ui.dart';

/// What the ⋮ menu of an Upcoming row does.
sealed class _RowAction {
  const new();
}

final class _Reschedule extends _RowAction {
  const new(this.followUp);
  final FollowUp followUp;
}

final class _Edit extends _RowAction {
  const new(this.entry);
  final AgendaEntry entry;
}

final class _Remove extends _RowAction {
  const new(this.followUp);
  final FollowUp followUp;
}

final class _Open extends _RowAction {
  const new();
}

/// One person's items on one day, on Upcoming's list and calendar (F-021): the
/// Reach out card header (same look on both tabs) with each item on its own
/// line and a ⋮ menu, without contact buttons (nothing is due yet).
class UpcomingRowCard extends ConsumerWidget {
  const new({required this.row, super.key});

  final AgendaRow row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final person = ref.watch(personProvider(row.personId)).value;
    final circle = ref
        .watch(circlesProvider)
        .value
        ?.map((c) => c.circle)
        .where((c) => c.id == person?.circleId)
        .firstOrNull;
    final hue = circle == null ? null : accentOf(circle.color);
    // F-022: a count only, never the ideas themselves (BR-GIFT-04).
    final giftIdeas = ref.watch(openGiftIdeaCountProvider)[row.personId] ?? 0;
    final day = today.add(Duration(days: row.daysUntil));
    final dayKey = dayParam(day);
    final name = row.label;
    final followUps = [
      for (final e in row.entries)
        if (e case AgendaFollowUp(:final followUp)) followUp,
    ];
    final actions = <(_RowAction, String, String)>[
      if (followUps.firstOrNull case final f?)
        (
          _Reschedule(f),
          l10n.followUp_reschedule,
          'upcoming-reschedule-${f.id}',
        ),
      for (final e in row.entries)
        (
          _Edit(e),
          row.entries.length == 1
              ? l10n.person_edit
              : l10n.upcoming_editWhat(_what(context, e)),
          'upcoming-edit-${_entryId(e)}',
        ),
      // F-021 change 3: remove a reconnect here too (Undo right after).
      for (final f in followUps)
        (_Remove(f), l10n.followUp_dismiss, 'upcoming-remove-${f.id}'),
      (const _Open(), l10n.upcoming_openProfile, 'upcoming-open-$dayKey'),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: AppCard(
        testId: 'upcoming-${row.personId}-$dayKey',
        hue: hue,
        onTap: () => context.push('${RoutePaths.people}/${row.personId}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PersonRowHeader(
              avatarTestId: 'upcoming-${row.personId}-$dayKey-avatar',
              name: name,
              hue: hue,
              subtitle: [
                if (circle != null) context.circleName(circle),
                context.followUpDayText(day, today),
                if (row.daysUntil > 1) context.countdown(row.daysUntil),
              ].join(' · '),
              subtitleSpoken: [
                if (circle != null) context.circleName(circle),
                context.followUpDayText(day, today, spoken: true),
                if (row.daysUntil > 1) context.countdown(row.daysUntil),
              ].join(' · '),
              trailing: TestId(
                'upcoming-menu-${row.personId}-$dayKey',
                child: PopupMenuButton<_RowAction>(
                  icon: Icon(
                    Icons.adaptive.more,
                    semanticLabel: l10n.upcoming_menuTooltip(name),
                  ),
                  tooltip: l10n.upcoming_menuTooltip(name),
                  onSelected: (a) => _run(context, ref, a),
                  itemBuilder: (_) => [
                    for (final (action, label, id) in actions)
                      PopupMenuItem(
                        key: Key(id),
                        value: action,
                        child: Text(label),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final e in row.entries)
              TestId(
                _entryTestId(e),
                child: switch (e) {
                  AgendaDate(:final item) => PersonReasonLine(
                    icon: item.date.kind.icon,
                    label: [
                      context.dateTitle(item.date),
                      ?context.yearsText(item.date, item.years),
                      if (item.date.kind == DateKind.birthday && giftIdeas > 0)
                        l10n.upcoming_giftIdeas(giftIdeas),
                    ].join(' · '),
                  ),
                  AgendaFollowUp(:final followUp) => PersonReasonLine(
                    icon: followUp.origin == FollowUpOrigin.weeklyPlan
                        ? Icons.event_note_rounded
                        : Icons.event_repeat_rounded,
                    label: [
                      l10n.followUp_label,
                      if (followUp.origin == FollowUpOrigin.weeklyPlan)
                        l10n.upcoming_planned,
                      if (followUp.dueTime case final t?)
                        context.dayTimeText(t),
                      ?followUp.topics,
                    ].join(' · '),
                  ),
                },
              ),
          ],
        ),
      ),
    );
  }

  static String _entryId(AgendaEntry e) => switch (e) {
    AgendaDate(:final item) => item.date.id,
    AgendaFollowUp(:final followUp) => followUp.id,
  };

  /// Kept from v1 so each item stays findable (tests, the tour).
  static String _entryTestId(AgendaEntry e) => switch (e) {
    AgendaDate(:final item) => 'upcoming-${item.date.id}',
    AgendaFollowUp(:final followUp) => 'upcoming-follow-up-${followUp.id}',
  };

  static String _what(BuildContext context, AgendaEntry e) => switch (e) {
    AgendaDate(:final item) => context.dateTitle(item.date),
    AgendaFollowUp() => context.l10n.followUp_label,
  };

  Future<void> _run(BuildContext context, WidgetRef ref, _RowAction a) async {
    switch (a) {
      case _Reschedule(:final followUp):
        await rescheduleFollowUp(context, ref, followUp);
      case _Edit(entry: AgendaFollowUp(:final followUp)):
        await FollowUpSheet.show(
          context,
          personId: followUp.personId,
          followUp: followUp,
        );
      case _Edit(entry: AgendaDate(:final item)):
        final dates = await ref
            .read(datesRepositoryProvider)
            .watchDates(item.date.personId)
            .first;
        if (!context.mounted) return;
        await editImportantDate(
          context,
          ref,
          personId: item.date.personId,
          dates: dates,
          date: item.date,
        );
      case _Remove(:final followUp):
        final controller = ref.read(followUpsControllerProvider.notifier);
        final messenger = ScaffoldMessenger.of(context);
        final l10n = context.l10n;
        await controller.dismiss(followUp.id);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            appSnackBar(
              message: l10n.followUp_dismissedSnack,
              actionLabel: l10n.common_undo,
              actionId: 'btn-undo',
              onAction: () => controller.reopen(followUp.id),
            ),
          );
      case _Open():
        unawaited(context.push('${RoutePaths.people}/${row.personId}'));
    }
  }
}

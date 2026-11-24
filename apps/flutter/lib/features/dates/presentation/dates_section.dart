import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/dates/domain/date_rules.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/dates/presentation/date_editor_sheet.dart';
import 'package:circles/features/dates/presentation/date_presentation.dart';
import 'package:circles/features/dates/presentation/dates_controller.dart';
import 'package:circles/features/people/presentation/people_controller.dart';
import 'package:circles/features/reminders/domain/reminder_rules.dart';
import 'package:circles/features/reminders/presentation/reminder_settings_screen.dart';
import 'package:circles/features/reminders/presentation/reminders_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The next date within the Upcoming window, highlighted under the name on
/// the person page (F-004 AC9). Empty when there is none.
class NextDateHighlight extends ConsumerWidget {
  const new({required this.personId, super.key});

  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final dates = ref.watch(datesProvider(personId)).value ?? const [];
    final next = upcoming([for (final d in dates) (d, '')], today).firstOrNull;
    if (next == null) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            next.date.kind.icon,
            size: AppSizes.iconSm,
            color: colors.primary,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              context.nextDateSummary(next.date, today),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(color: colors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Important dates" on a person page (F-004).
class DatesSection extends ConsumerWidget {
  const new({required this.personId, super.key});

  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final dates =
        ref.watch(datesProvider(personId)).value ?? const <ImportantDate>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          l10n.dates_title,
          action: AppButton(
            testId: 'btn-add-date',
            label: l10n.dates_add,
            icon: Icons.add_rounded,
            variant: AppButtonVariant.text,
            onPressed: () => _edit(context, ref, dates, null),
          ),
        ),
        if (dates.isEmpty)
          Text(
            l10n.dates_empty,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        for (final d in dates)
          TestId(
            'date-${d.id}',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(d.kind.icon),
              title: Text(context.dateTitle(d)),
              subtitle: Text(_subtitle(context, d, today)),
              onTap: () => _edit(context, ref, dates, d),
            ),
          ),
      ],
    );
  }

  String _subtitle(BuildContext context, ImportantDate d, DateTime today) {
    final next = nextOccurrence(d, today);
    return [
      context.storedDateText(d.date),
      if (next == null)
        context.l10n.date_past
      else ...[
        context.countdown(next.difference(today).inDays),
        ?context.yearsText(d, yearsOn(d, next)),
      ],
    ].join(' · ');
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    List<ImportantDate> dates,
    ImportantDate? date,
  ) async {
    final controller = ref.read(datesControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final circleId = ref.read(personProvider(personId)).value?.circleId;
    final result = await DateEditorSheet.show(
      context,
      existing: dates,
      date: date,
      circleRules:
          ref.read(circleRulesProvider).value?[circleId] ??
          const ReminderRules(),
    );
    switch (result) {
      case DateSaved(:final draft) when date == null:
        await controller.create(personId, draft);
        await maybeExplainReminderPermission(ref);
      case DateSaved(:final draft):
        await controller.update(date!.id, draft);
        await maybeExplainReminderPermission(ref);
      case DateDeleted():
        await controller.delete(date!.id);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(l10n.date_deleted),
              action: SnackBarAction(
                key: const Key('btn-undo'),
                label: l10n.common_undo,
                onPressed: () => controller.undoDelete(date.id),
              ),
            ),
          );
      case null:
        break;
    }
  }
}

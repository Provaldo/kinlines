import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/dates/domain/date_rules.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/dates/presentation/date_editor_sheet.dart';
import 'package:kinlines/features/dates/presentation/date_presentation.dart';
import 'package:kinlines/features/dates/presentation/dates_controller.dart';
import 'package:kinlines/features/people/presentation/people_controller.dart';
import 'package:kinlines/features/reminders/domain/reminder_rules.dart';
import 'package:kinlines/features/reminders/presentation/reminder_settings_screen.dart';
import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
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
            onPressed: () => editImportantDate(
              context,
              ref,
              personId: personId,
              dates: dates,
            ),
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
              onTap: () => editImportantDate(
                context,
                ref,
                personId: personId,
                dates: dates,
                date: d,
              ),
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
}

/// Add ([date] null) or edit one of [personId]'s dates in the date sheet, then
/// save, delete with Undo (F-004). Also used by Upcoming (F-021), which can
/// start a new one with [initialKind] / [initialDay]. True when saved.
Future<bool> editImportantDate(
  BuildContext context,
  WidgetRef ref, {
  required String personId,
  required List<ImportantDate> dates,
  ImportantDate? date,
  DateKind? initialKind,
  DateTime? initialDay,
}) async {
  final controller = ref.read(datesControllerProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final circleId = ref.read(personProvider(personId)).value?.circleId;
  final result = await DateEditorSheet.show(
    context,
    existing: dates,
    date: date,
    circleRules:
        ref.read(circleRulesProvider).value?[circleId] ?? const ReminderRules(),
    initialKind: initialKind,
    initialDay: initialDay,
  );
  switch (result) {
    case DateSaved(:final draft) when date == null:
      await controller.create(personId, draft);
      await maybeExplainReminderPermission(ref);
      return true;
    case DateSaved(:final draft):
      await controller.update(date!.id, draft);
      await maybeExplainReminderPermission(ref);
      return true;
    case DateDeleted():
      await controller.delete(date!.id);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          appSnackBar(
            message: l10n.date_deleted,
            actionLabel: l10n.common_undo,
            actionId: 'btn-undo',
            onAction: () => controller.undoDelete(date.id),
          ),
        );
      return false;
    case null:
      return false;
  }
}

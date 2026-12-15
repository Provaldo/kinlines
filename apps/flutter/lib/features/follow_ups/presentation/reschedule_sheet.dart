import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/core/utils/day_time.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up_rules.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_up_presentation.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:material_ui/material_ui.dart';

/// What the Reschedule sheet returns: a quick day, or "pick a day".
typedef _Choice = ({DateTime? day});

/// Reschedule (BR-FU-06, polish #12): a small sheet with quick days and
/// "Pick a day…" (then an optional time). Saves at once and offers Undo.
Future<void> rescheduleFollowUp(
  BuildContext context,
  WidgetRef ref,
  FollowUp followUp,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final controller = ref.read(followUpsControllerProvider.notifier);
  final today = ref.read(todayProvider);

  final choice = await showModalBottomSheet<_Choice>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => _RescheduleSheet(today: today),
  );
  if (choice == null || !context.mounted) return;

  var day = choice.day;
  var time = followUp.dueTime;
  if (day == null) {
    final picked = await showDatePicker(
      context: context,
      builder: keepTooltipSemantics,
      initialDate: followUp.dueDate.isBefore(today) ? today : followUp.dueDate,
      firstDate: today, // BR-FU-01: not in the past
      lastDate: DateTime(today.year + 5),
    );
    if (picked == null || !context.mounted) return;
    day = DateTime.utc(picked.year, picked.month, picked.day);
    // The time is optional: Skip keeps the current one.
    final initial = time ?? const DayTime(19, 0);
    final pickedTime = await showTimePicker(
      context: context,
      builder: keepTooltipSemantics,
      initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
      helpText: l10n.reschedule_timeHelp,
      cancelText: l10n.reschedule_skipTime,
    );
    if (pickedTime != null) time = DayTime(pickedTime.hour, pickedTime.minute);
    if (!context.mounted) return;
  }

  final before = FollowUpDraft.fromFollowUp(followUp);
  final moved = followUp.copyWith(dueDate: day, dueTime: time);
  await controller.update(
    followUp.id,
    before.copyWith(dueDate: day, dueTime: time),
  );
  if (!context.mounted) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      appSnackBar(
        message: l10n.reschedule_moved(context.followUpWhenText(moved, today)),
        actionLabel: l10n.common_undo,
        actionId: 'btn-undo',
        onAction: () => controller.update(followUp.id, before),
      ),
    );
}

class _RescheduleSheet extends StatelessWidget {
  const new({required this.today});

  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final format = DateFormat.MMMEd(
      Localizations.localeOf(context).toLanguageTag(),
    );
    return TestId(
      'sheet-reschedule',
      child: Padding(
        padding: sheetInsets(context),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                title: Semantics(
                  header: true,
                  child: Text(
                    l10n.reschedule_title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              for (final (option, day) in rescheduleOptions(today))
                TestId(
                  'reschedule-${switch (option) {
                    RescheduleOption.tomorrow => 'tomorrow',
                    RescheduleOption.weekend => 'weekend',
                    RescheduleOption.nextWeek => 'next-week',
                  }}',
                  child: ListTile(
                    leading: Icon(switch (option) {
                      RescheduleOption.tomorrow => Icons.wb_twilight_rounded,
                      RescheduleOption.weekend => Icons.weekend_outlined,
                      RescheduleOption.nextWeek => Icons.date_range_rounded,
                    }),
                    title: Text(switch (option) {
                      RescheduleOption.tomorrow => l10n.followUp_tomorrow,
                      RescheduleOption.weekend
                          when today.weekday == DateTime.sunday =>
                        l10n.reschedule_nextWeekend,
                      RescheduleOption.weekend => l10n.reschedule_weekend,
                      RescheduleOption.nextWeek => l10n.reschedule_nextWeek,
                    }),
                    trailing: SpokenText(
                      format.format(day),
                      spoken: context.dayText(day, spoken: true),
                    ),
                    onTap: () => Navigator.of(context).pop((day: day)),
                  ),
                ),
              TestId(
                'reschedule-pick',
                child: ListTile(
                  leading: const Icon(Icons.calendar_month_outlined),
                  title: Text(l10n.reschedule_pick),
                  onTap: () => Navigator.of(context).pop((day: null)),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}

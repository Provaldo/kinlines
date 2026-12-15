import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/dates/domain/reminder_offset.dart';
import 'package:material_ui/material_ui.dart';

/// The label of one reminder: "On the day", "2 hours before", "1 week before".
String reminderLabel(BuildContext context, ReminderOffset o) {
  final l10n = context.l10n;
  return switch (o.unit) {
    ReminderUnit.hour => l10n.remind_hoursBefore(o.n),
    ReminderUnit.day => l10n.remind_daysBefore(o.n),
    ReminderUnit.week => l10n.remind_weeksBefore(o.n),
    ReminderUnit.month => l10n.remind_monthsBefore(o.n),
  };
}

/// A date's set of reminders (F-007 change 1, BR-REM-08): optional
/// **Circle default**, the quick pills **On the day** and **1 week before**
/// (independent toggles), custom pills (tap to remove) and **+ Custom**.
///
/// [value] null = circle default, whose reminders are [circleDefault]; any
/// change starts an explicit set from what's shown.
class ReminderSetPicker extends StatelessWidget {
  const new({
    required this.testIdPrefix,
    required this.value,
    required this.circleDefault,
    required this.onChanged,
    this.allowCircleDefault = true,
    super.key,
  });

  final String testIdPrefix;
  final List<ReminderOffset>? value;
  final List<ReminderOffset> circleDefault;
  final ValueChanged<List<ReminderOffset>?> onChanged;

  /// False in the circle rules sheet (it *is* the circle default).
  final bool allowCircleDefault;

  static const List<ReminderOffset> _quick = [
    ReminderOffset.onTheDay,
    ReminderOffset.oneWeek,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shown = value ?? circleDefault;
    final custom = [
      for (final o in shown)
        if (!_quick.contains(o)) o,
    ];
    final full = shown.length >= maxRemindersPerDate;

    void toggle(ReminderOffset o) => onChanged(
      shown.contains(o)
          ? [
              for (final x in shown)
                if (x != o) x,
            ]
          : addOffset(shown, o),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            if (allowCircleDefault)
              AppFilterChip(
                testId: '$testIdPrefix-circle',
                label: l10n.remind_circleDefault,
                selected: value == null,
                onTap: () => onChanged(null),
              ),
            AppFilterChip(
              testId: '$testIdPrefix-day',
              label: l10n.remind_onDay,
              selected: shown.contains(ReminderOffset.onTheDay),
              onTap: () => toggle(ReminderOffset.onTheDay),
            ),
            AppFilterChip(
              testId: '$testIdPrefix-week',
              label: l10n.remind_weeksBefore(1),
              selected: shown.contains(ReminderOffset.oneWeek),
              onTap: () => toggle(ReminderOffset.oneWeek),
            ),
            for (final o in custom)
              Semantics(
                label: l10n.remind_remove(reminderLabel(context, o)),
                excludeSemantics: true,
                button: true,
                child: AppFilterChip(
                  testId: '$testIdPrefix-${o.n}${o.unit.key}',
                  label: reminderLabel(context, o),
                  icon: Icons.close_rounded,
                  selected: false,
                  onTap: () => toggle(o),
                ),
              ),
            // Hidden at the limit; the hint below says why.
            if (!full)
              AppFilterChip(
                testId: '$testIdPrefix-custom',
                label: l10n.remind_custom,
                icon: Icons.add_rounded,
                selected: false,
                onTap: () async {
                  final o = await showCustomReminderDialog(context);
                  if (o != null) onChanged(addOffset(shown, o));
                },
              ),
          ],
        ),
        if (shown.isEmpty || full) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            shown.isEmpty ? l10n.remind_none : l10n.remind_max,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// "n units before" (0–9; hours · days · weeks · months), calendar-style.
Future<ReminderOffset?> showCustomReminderDialog(BuildContext context) =>
    showDialog<ReminderOffset>(
      context: context,
      builder: (_) => const _CustomReminderDialog(),
    );

class _CustomReminderDialog extends StatefulWidget {
  const new();

  @override
  State<_CustomReminderDialog> createState() => _CustomReminderDialogState();
}

class _CustomReminderDialogState extends State<_CustomReminderDialog> {
  int _n = 1;
  ReminderUnit _unit = ReminderUnit.day;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    final units = [
      (ReminderUnit.hour, l10n.remind_unitHour),
      (ReminderUnit.day, l10n.remind_unitDay),
      (ReminderUnit.week, l10n.remind_unitWeek),
      (ReminderUnit.month, l10n.remind_unitMonth),
    ];
    final preview = ReminderOffset(n: _n, unit: _unit).normalized;

    return AlertDialog(
      title: Text(l10n.remind_customTitle),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          TestId(
            'field-reminder-amount',
            child: DropdownButtonFormField<int>(
              initialValue: _n,
              decoration: InputDecoration(labelText: l10n.remind_amount),
              items: [
                for (var n = 0; n <= maxReminderAmount; n++)
                  DropdownMenuItem(value: n, child: Text(n.toString())),
              ],
              onChanged: (n) => setState(() => _n = n ?? _n),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (unit, label) in units)
                AppFilterChip(
                  testId: 'reminder-unit-${unit.key}',
                  label: label,
                  selected: _unit == unit,
                  onTap: () => setState(() => _unit = unit),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            liveRegion: true,
            child: Text(
              reminderLabel(context, preview),
              style: text.titleSmall,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _unit == ReminderUnit.hour
                ? l10n.remind_hoursHelp
                : l10n.remind_otherUnitsHelp,
            key: const Key('reminder-unit-help'),
            style: muted,
          ),
        ],
      ),
      actions: [
        AppButton(
          testId: 'btn-cancel-reminder',
          label: l10n.common_cancel,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(context).pop(),
        ),
        AppButton(
          testId: 'btn-add-reminder',
          label: l10n.remind_add,
          onPressed: () => Navigator.of(context).pop(preview),
        ),
      ],
    );
  }
}

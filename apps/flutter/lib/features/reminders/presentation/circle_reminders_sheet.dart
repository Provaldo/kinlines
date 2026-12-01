import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/features/circles/data/circles_providers.dart';
import 'package:circles/features/circles/domain/circle.dart';
import 'package:circles/features/circles/presentation/circle_presentation.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/reminders/domain/reminder_rules.dart';
import 'package:circles/features/reminders/presentation/reminder_choice.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A circle's reminder rules per kind of date and for follow-ups (F-007,
/// BR-REM-06). Test id: `circle-reminders-<circleId>`.
class CircleRemindersSheet extends ConsumerStatefulWidget {
  const new({required this.circle, super.key});

  final Circle circle;

  static Future<void> show(BuildContext context, Circle circle) =>
      showGuardedSheet<void>(
        context: context,
        builder: (_) => CircleRemindersSheet(circle: circle),
      );

  @override
  ConsumerState<CircleRemindersSheet> createState() => _State();
}

class _State extends ConsumerState<CircleRemindersSheet> {
  late ReminderRules _rules = widget.circle.reminderRules;

  Future<void> _save() async {
    await ref
        .read(circlesRepositoryProvider)
        .setReminderRules(widget.circle.id, _rules);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) =>
      UnsavedChangesGuard(values: () => _rules, child: _sheet(context));

  Widget _sheet(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final rows = [
      (DateKind.birthday, l10n.circleReminders_birthdays),
      (DateKind.anniversary, l10n.circleReminders_anniversaries),
      (DateKind.nameDay, l10n.circleReminders_nameDays),
      (DateKind.custom, l10n.circleReminders_other),
    ];

    return TestId(
      'circle-reminders-${widget.circle.id}',
      child: SingleChildScrollView(
        padding:
            sheetInsets(context) +
            const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              0,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.circleReminders_title(context.circleName(widget.circle)),
                style: text.titleLarge,
              ),
            ),
            for (final (kind, label) in rows) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(label, style: text.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              ReminderSetPicker(
                testIdPrefix: 'rule-${kind.key}',
                allowCircleDefault: false,
                value: _rules.offsetsFor(kind),
                circleDefault: _rules.offsetsFor(kind),
                onChanged: (v) => setState(
                  () => _rules = _rules.copyWith(
                    dateOffsets: {..._rules.dateOffsets, kind: v!},
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.circleReminders_followUps, style: text.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final (on, label, id) in [
                  (true, l10n.remind_on, 'on'),
                  (false, l10n.remind_off, 'off'),
                ])
                  AppFilterChip(
                    testId: 'rule-follow-up-$id',
                    label: label,
                    selected: _rules.followUpsOn == on,
                    onTap: () =>
                        setState(() => _rules = _rules.copyWith(followUps: on)),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              testId: 'btn-save-circle-reminders',
              label: l10n.common_save,
              expand: true,
              onPressed: _save,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              testId: 'btn-reset-circle-reminders',
              label: l10n.circleReminders_reset,
              variant: AppButtonVariant.text,
              expand: true,
              onPressed: () => setState(() => _rules = const ReminderRules()),
            ),
          ],
        ),
      ),
    );
  }
}

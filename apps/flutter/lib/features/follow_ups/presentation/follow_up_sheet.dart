import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/app_router.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/core/utils/day_time.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up_rules.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_up_presentation.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:kinlines/features/reminders/domain/reminders.dart';
import 'package:kinlines/features/reminders/presentation/reminder_settings_screen.dart';
import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom sheet to add or edit a follow-up (F-006). Saves itself and pops
/// `true`.
class FollowUpSheet extends ConsumerStatefulWidget {
  const new({
    required this.personId,
    this.followUp,
    this.initialDay,
    super.key,
  });

  final String personId;

  /// `null` to add one.
  final FollowUp? followUp;

  /// The day a new one starts on (the day picked on Upcoming's calendar,
  /// F-021); "In a week" when null or in the past.
  final DateTime? initialDay;

  static Future<bool?> show(
    BuildContext context, {
    required String personId,
    FollowUp? followUp,
    DateTime? initialDay,
  }) => showGuardedSheet<bool>(
    context: context,
    builder: (_) => FollowUpSheet(
      personId: personId,
      followUp: followUp,
      initialDay: initialDay,
    ),
  );

  /// Opens the sheet on the root navigator (when the caller's page may be
  /// gone, e.g. a snackbar action).
  static Future<bool?> showFromRoot(WidgetRef ref, {required String personId}) {
    final context = ref.read(rootNavigatorKeyProvider).currentContext;
    if (context == null) return Future.value();
    return show(context, personId: personId);
  }

  @override
  ConsumerState<FollowUpSheet> createState() => _FollowUpSheetState();
}

class _FollowUpSheetState extends ConsumerState<FollowUpSheet> {
  late final _topics = TextEditingController(text: widget.followUp?.topics);
  late DateTime _day = widget.followUp?.dueDate ?? _startDay();

  DateTime _startDay() {
    final today = ref.read(todayProvider);
    final day = widget.initialDay;
    return day == null || day.isBefore(today)
        ? quickDay(QuickDay.inAWeek, today)
        : day;
  }

  late bool _notify = widget.followUp?.notify ?? true;
  late DayTime? _time = widget.followUp?.dueTime;
  String? _error;

  @override
  void dispose() {
    _topics.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = ref.read(todayProvider);
    final picked = await showDatePicker(
      context: context,
      builder: keepTooltipSemantics,
      initialDate: _day.isBefore(today) ? today : _day,
      firstDate: today, // BR-FU-01: not in the past
      lastDate: DateTime(today.year + 5),
    );
    if (picked != null) {
      setState(() {
        _day = DateTime.utc(picked.year, picked.month, picked.day);
        _error = null;
      });
    }
  }

  Future<void> _pickTime() async {
    final initial = _time ?? const DayTime(19, 0);
    final picked = await showTimePicker(
      context: context,
      builder: keepTooltipSemantics,
      initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
    );
    if (picked != null) {
      setState(() => _time = DayTime(picked.hour, picked.minute));
    }
  }

  Future<void> _save() async {
    final today = ref.read(todayProvider);
    final validation = validateFollowUp(
      FollowUpDraft(
        dueDate: _day,
        topics: _topics.text,
        notify: _notify,
        dueTime: _time,
      ),
      today: today,
      originalDueDate: widget.followUp?.dueDate,
    );
    switch (validation) {
      case FollowUpValid(:final draft):
        final controller = ref.read(followUpsControllerProvider.notifier);
        if (widget.followUp == null) {
          await controller.create(widget.personId, draft);
        } else {
          await controller.update(widget.followUp!.id, draft);
        }
        if (mounted) Navigator.of(context).pop(true);
        await maybeExplainReminderPermission(ref);
      case FollowUpInvalid(:final error):
        setState(
          () => _error = switch (error) {
            FollowUpError.pastDay => context.l10n.followUp_errorPast,
            FollowUpError.tooLong => context.l10n.form_errorTooLong(
              maxTopicsLength,
            ),
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) => UnsavedChangesGuard(
    values: () => (_topics.text, _day, _notify, _time),
    listenable: _topics,
    child: _sheet(context),
  );

  /// Remind me: Yes (with when) / No (polish #25, #27).
  List<(bool, String, String)> _remindChoices(BuildContext context) {
    final l10n = context.l10n;
    final settings = ref.watch(reminderSettingsProvider).value;
    final at = context.dayTimeText(
      _time ?? DayTime(settings?.hour ?? 9, settings?.minute ?? 0),
    );
    return [
      (true, l10n.followUp_remindYesAt(at), 'on'),
      (false, l10n.followUp_remindNo, 'off'),
    ];
  }

  Widget _sheet(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayProvider);
    final quick = {for (final q in QuickDay.values) q: quickDay(q, today)};
    final isQuick = quick.containsValue(_day);

    return Padding(
      padding: sheetInsets(context),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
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
                widget.followUp == null
                    ? l10n.followUp_sheetTitle
                    : l10n.followUp_editTitle,
                style: text.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.followUp_when, style: text.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final MapEntry(key: q, value: day) in quick.entries)
                  AppFilterChip(
                    testId: 'follow-up-day-${q.name}',
                    label: switch (q) {
                      QuickDay.today => l10n.followUp_today,
                      QuickDay.tomorrow => l10n.followUp_tomorrow,
                      QuickDay.inAWeek => l10n.followUp_inAWeek,
                    },
                    selected: _day == day,
                    onTap: () => setState(() {
                      _day = day;
                      _error = null;
                    }),
                  ),
                AppFilterChip(
                  testId: 'follow-up-day-pick',
                  label: isQuick
                      ? l10n.followUp_pickDate
                      : context.followUpDayText(_day, today),
                  semanticLabel: isQuick
                      ? null
                      : context.followUpDayText(_day, today, spoken: true),
                  icon: Icons.calendar_month_outlined,
                  selected: !isQuick,
                  onTap: _pickDate,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.followUp_time, style: text.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                AppFilterChip(
                  testId: 'follow-up-time',
                  label: _time == null
                      ? l10n.followUp_addTime
                      : context.dayTimeText(_time!),
                  icon: Icons.schedule_rounded,
                  selected: _time != null,
                  onTap: _pickTime,
                ),
                if (_time != null)
                  AppFilterChip(
                    testId: 'follow-up-time-clear',
                    label: l10n.followUp_noTime,
                    selected: false,
                    onTap: () => setState(() => _time = null),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              testId: 'field-follow-up-topics',
              label: l10n.followUp_topics,
              controller: _topics,
              multiline: true,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.followUp_remind, style: text.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            // Polish #25: each choice says what it means ("at 18:00").
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final (value, label, id) in _remindChoices(context))
                  AppFilterChip(
                    testId: 'follow-up-remind-$id',
                    label: label,
                    selected: _notify == value,
                    onTap: () => setState(() => _notify = value),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              switch (ref.watch(reminderSettingsProvider).value) {
                ReminderSettings(enabled: false) => l10n.followUp_remindAllOff,
                _ when _time != null => l10n.followUp_remindHelpTimed,
                final s => l10n.followUp_remindHelpDaily(
                  context.dayTimeText(DayTime(s?.hour ?? 9, s?.minute ?? 0)),
                ),
              },
              key: const Key('follow-up-remind-help'),
              style: text.bodySmall,
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: text.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              testId: 'btn-save-follow-up',
              label: l10n.common_save,
              expand: true,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

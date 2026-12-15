import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/dates/domain/date_rules.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/dates/domain/reminder_offset.dart';
import 'package:kinlines/features/dates/presentation/date_presentation.dart';
import 'package:kinlines/features/reminders/domain/reminder_rules.dart';
import 'package:kinlines/features/reminders/presentation/reminder_choice.dart';
import 'package:material_ui/material_ui.dart';

sealed class DateEditorResult {
  const new();
}

final class DateSaved extends DateEditorResult {
  const new(this.draft);

  /// Validated (BR-DATE-01/02).
  final DateDraft draft;
}

final class DateDeleted extends DateEditorResult {
  const new();
}

/// Bottom sheet to add or edit an important date (F-004). Day / month / year
/// are separate fields so the year can stay unknown.
class DateEditorSheet extends StatefulWidget {
  const new({
    required this.existing,
    this.date,
    this.circleRules = const ReminderRules(),
    this.initialKind,
    this.initialDay,
    super.key,
  });

  /// The person's dates (BR-DATE-02 one birthday).
  final List<ImportantDate> existing;

  /// `null` to add a date.
  final ImportantDate? date;

  /// The person's circle rules, shown when "Circle default" is selected.
  final ReminderRules circleRules;

  /// For a new date: the kind chosen on Upcoming's "+" (F-021 change 1).
  final DateKind? initialKind;

  /// For a new date: the day picked on Upcoming's calendar. Fills day and
  /// month; the year only for "other" (a birth or start year is unknown).
  final DateTime? initialDay;

  static Future<DateEditorResult?> show(
    BuildContext context, {
    required List<ImportantDate> existing,
    ImportantDate? date,
    ReminderRules circleRules = const ReminderRules(),
    DateKind? initialKind,
    DateTime? initialDay,
  }) => showGuardedSheet<DateEditorResult>(
    context: context,
    builder: (_) => DateEditorSheet(
      existing: existing,
      date: date,
      circleRules: circleRules,
      initialKind: initialKind,
      initialDay: initialDay,
    ),
  );

  @override
  State<DateEditorSheet> createState() => _DateEditorSheetState();
}

class _DateEditorSheetState extends State<DateEditorSheet> {
  late final _label = TextEditingController(text: widget.date?.label);
  late final _day = TextEditingController(
    text: (widget.date?.date.day ?? widget.initialDay?.day)?.toString(),
  );
  late final _year = TextEditingController(
    text:
        (widget.date?.date.year ??
                (_kind == DateKind.custom ? widget.initialDay?.year : null))
            ?.toString(),
  );
  late int? _month = widget.date?.date.month ?? widget.initialDay?.month;
  late DateKind _kind =
      widget.date?.kind ??
      widget.initialKind ??
      (canAddBirthday(widget.existing)
          ? DateKind.birthday
          : DateKind.anniversary);
  late List<ReminderOffset>? _remind = widget.date?.reminders;
  late bool _repeats =
      (widget.date?.recurrence ?? Recurrence.yearly) == Recurrence.yearly;
  String? _error;

  @override
  void dispose() {
    _label.dispose();
    _day.dispose();
    _year.dispose();
    super.dispose();
  }

  List<ImportantDate> get _others => [
    for (final d in widget.existing)
      if (d.id != widget.date?.id) d,
  ];

  void _save() {
    final l10n = context.l10n;
    final day = int.tryParse(_day.text);
    final year = int.tryParse(_year.text);
    if (_month == null || day == null) {
      setState(() => _error = l10n.date_errorInvalidDay);
      return;
    }
    final draft = DateDraft(
      kind: _kind,
      label: _kind == DateKind.custom ? _label.text : null,
      date: StoredDate(_month!, day, year: year),
      recurrence: _repeats ? Recurrence.yearly : Recurrence.none,
      reminders: _remind,
    );
    switch (validateDate(draft, _others)) {
      case DateValid(:final draft):
        Navigator.of(context).pop(DateSaved(draft));
      case DateInvalid(:final error):
        setState(
          () => _error = switch (error) {
            DateError.invalidDay => l10n.date_errorInvalidDay,
            DateError.labelRequired => l10n.date_errorLabel,
            DateError.yearRequired => l10n.date_errorYear,
            DateError.secondBirthday => l10n.date_errorBirthday,
            DateError.tooLong => l10n.form_errorTooLong(maxDateLabelLength),
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) => UnsavedChangesGuard(
    values: () =>
        (_label.text, _day.text, _year.text, _month, _kind, _remind, _repeats),
    listenable: Listenable.merge([_label, _day, _year]),
    child: _sheet(context),
  );

  Widget _sheet(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final birthdayAllowed = canAddBirthday(_others);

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
                widget.date == null
                    ? l10n.date_editorNew
                    : l10n.date_editorEdit,
                style: text.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.date_kind, style: text.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final k in DateKind.values)
                  if (k != DateKind.birthday || birthdayAllowed)
                    AppFilterChip(
                      testId: 'date-kind-${k.key}',
                      label: context.dateKindLabel(k),
                      icon: k.icon,
                      selected: k == _kind,
                      onTap: () => setState(() {
                        _kind = k;
                        _error = null;
                        if (k != DateKind.custom) _repeats = true;
                      }),
                    ),
              ],
            ),
            if (_kind == DateKind.custom) ...[
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                testId: 'field-date-label',
                label: l10n.date_label,
                controller: _label,
                maxLength: maxDateLabelLength,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            TestId(
              'field-date-month',
              child: DropdownButtonFormField<int>(
                initialValue: _month,
                decoration: InputDecoration(labelText: l10n.date_month),
                items: [
                  for (var m = 1; m <= 12; m++)
                    DropdownMenuItem(
                      value: m,
                      child: Text(context.monthName(m)),
                    ),
                ],
                onChanged: (m) => setState(() {
                  _month = m;
                  _error = null;
                }),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              testId: 'field-date-day',
              label: l10n.date_day,
              controller: _day,
              numeric: true,
              maxLength: 2,
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              testId: 'field-date-year',
              label: l10n.date_year,
              helperText: l10n.date_yearHelp,
              controller: _year,
              numeric: true,
              maxLength: 4,
              onChanged: (_) => setState(() => _error = null),
            ),
            if (_kind == DateKind.custom)
              TestId(
                'switch-date-repeats',
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.date_repeats),
                  value: _repeats,
                  onChanged: (v) => setState(() {
                    _repeats = v;
                    _error = null;
                  }),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.remind_title, style: text.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            ReminderSetPicker(
              testIdPrefix: 'date-remind',
              value: _remind,
              circleDefault: widget.circleRules.offsetsFor(_kind),
              onChanged: (v) => setState(() => _remind = v),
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
              testId: 'btn-save-date',
              label: l10n.common_save,
              expand: true,
              onPressed: _save,
            ),
            if (widget.date != null) ...[
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                testId: 'btn-delete-date',
                label: l10n.common_delete,
                variant: AppButtonVariant.text,
                expand: true,
                onPressed: () => Navigator.of(context).pop(const DateDeleted()),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

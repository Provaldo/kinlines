import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/core/utils/day_time.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/presentation/circle_presentation.dart';
import 'package:kinlines/features/circles/presentation/circles_controller.dart';
import 'package:kinlines/features/dates/presentation/date_presentation.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_up_presentation.dart';
import 'package:kinlines/features/goals/presentation/goal_presentation.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';
import 'package:kinlines/features/people/presentation/people_controller.dart';
import 'package:kinlines/features/weekly_plan/domain/weekly_plan.dart';
import 'package:kinlines/features/weekly_plan/presentation/weekly_plan_controller.dart';
import 'package:material_ui/material_ui.dart';

/// "Plan your week" (F-016): still-open items, suggestions, and the people
/// chosen for this week with a day, an optional time and note.
/// Test id: `screen-weekly-plan`.
class WeeklyPlanScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final view = ref.watch(weeklyPlanViewProvider);
    return TestId(
      'screen-weekly-plan',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.plan_title)),
        body: switch (view) {
          // Built once from the first snapshot: later data changes (e.g. our
          // own save) must not reset what the user is editing.
          AsyncValue(:final value?) => _PlanForm(view: value),
          AsyncError() => Center(child: Text(l10n.common_error)),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _PlanForm extends ConsumerStatefulWidget {
  const new({required this.view});

  final WeeklyPlanView view;

  @override
  ConsumerState<_PlanForm> createState() => _PlanFormState();
}

class _PlanFormState extends ConsumerState<_PlanForm> {
  late final WeeklyPlanView _view = widget.view;

  /// Chosen people in the order they were added.
  late final Map<String, PlanChoice> _chosen = {
    for (final MapEntry(key: id, value: f) in _view.current.entries)
      id: PlanChoice(
        personId: id,
        day: f.dueDate,
        time: f.dueTime,
        note: f.topics,
      ),
  };
  final Map<String, FollowUp> _moved = {};
  final Set<String> _letGo = {};
  final Map<String, TextEditingController> _notes = {};
  final Map<String, Person> _added = {};
  var _search = '';
  var _saving = false;

  @override
  void dispose() {
    for (final c in _notes.values) {
      c.dispose();
    }
    super.dispose();
  }

  Person? _person(String id) => _view.people[id] ?? _added[id];

  DateTime get _defaultDay {
    final days = _view.days;
    return days.length > 1 ? days[1] : days.first;
  }

  TextEditingController _noteFor(PlanChoice c) =>
      _notes.putIfAbsent(c.personId, () => TextEditingController(text: c.note));

  void _toggle(Person p) => setState(() {
    if (_chosen.remove(p.id) == null) {
      _added[p.id] = p;
      _chosen[p.id] = PlanChoice(personId: p.id, day: _defaultDay);
    } else {
      _moved.remove(p.id);
    }
  });

  void _move(FollowUp f, Person p) => setState(() {
    _letGo.remove(f.id);
    _moved[p.id] = f;
    _added[p.id] = p;
    _chosen.putIfAbsent(
      p.id,
      () => PlanChoice(
        personId: p.id,
        day: _defaultDay,
        time: f.dueTime,
        note: f.topics,
      ),
    );
  });

  Future<void> _pickTime(PlanChoice c) async {
    final initial = c.time ?? const DayTime(19, 0);
    final picked = await showTimePicker(
      context: context,
      builder: keepTooltipSemantics,
      initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
    );
    if (picked != null && mounted) {
      setState(
        () => _chosen[c.personId] = c.copyWith(
          time: DayTime(picked.hour, picked.minute),
        ),
      );
    }
  }

  bool get _canSave =>
      _chosen.isNotEmpty || _letGo.isNotEmpty || _view.current.isNotEmpty;

  Future<void> _save() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final l10n = context.l10n;
    await ref
        .read(weeklyPlanControllerProvider.notifier)
        .save(
          current: _view.current,
          chosen: [
            for (final c in _chosen.values)
              c.copyWith(note: _notes[c.personId]?.text ?? c.note),
          ],
          moved: _moved,
          letGo: _letGo,
        );
    // Close even if this widget was rebuilt meanwhile (device check).
    router.pop();
    messenger.showSnackBar(appSnackBar(message: l10n.plan_saved));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final carry = [
      for (final e in _view.carryOver)
        if (!_moved.containsKey(e.$2.id)) e,
    ];

    Widget header(String title, {String? id}) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: SectionHeader(title, key: id == null ? null : Key(id)),
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: SpokenText(
            l10n.plan_weekOf(DateFormat.MMMEd(locale).format(_view.week)),
            spoken: l10n.plan_weekOf(
              DateFormat.MMMMEEEEd(locale).format(_view.week),
            ),
            style: text.bodyMedium,
          ),
        ),

        // 1. Still open from before (BR-PLAN-03).
        if (carry.isNotEmpty) ...[
          header(l10n.plan_lastWeek, id: 'section-plan-carry'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(l10n.plan_lastWeekHelp, style: text.bodySmall),
          ),
          for (final (f, p) in carry)
            _Row(
              testId: 'plan-carry-${f.id}',
              title: displayLabel(p),
              subtitle: _letGo.contains(f.id)
                  ? l10n.plan_letGoDone
                  : context.followUpWhenText(f, today),
              subtitleSpoken: _letGo.contains(f.id)
                  ? null
                  : context.followUpWhenText(f, today, spoken: true),
              actions: [
                if (_letGo.contains(f.id))
                  AppButton(
                    testId: 'btn-plan-undo-${f.id}',
                    label: l10n.common_undo,
                    variant: AppButtonVariant.text,
                    onPressed: () => setState(() => _letGo.remove(f.id)),
                  )
                else ...[
                  AppButton(
                    testId: 'btn-plan-let-go-${f.id}',
                    label: l10n.plan_letGo,
                    variant: AppButtonVariant.text,
                    onPressed: () => setState(() => _letGo.add(f.id)),
                  ),
                  AppButton(
                    testId: 'btn-plan-move-${f.id}',
                    label: l10n.plan_move,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _move(f, p),
                  ),
                ],
              ],
            ),
        ],

        // 2. Last week, as an extra (owner decision 2026-12-01).
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: _ConnectedLastWeek(
            person: _person,
            isChosen: _chosen.containsKey,
            onTap: _toggle,
          ),
        ),

        // 3. Suggestions (BR-PLAN-02) and search.
        header(l10n.plan_suggestions, id: 'section-plan-suggestions'),
        if (_view.suggestions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(l10n.plan_suggestionsEmpty, style: text.bodyMedium),
          ),
        for (final s in _view.suggestions)
          _PickRow(
            testId: 'plan-suggestion-${s.person.id}',
            person: s.person,
            reason: _reasonText(context, s.reason, today),
            reasonSpoken: _reasonText(context, s.reason, today, spoken: true),
            chosen: _chosen.containsKey(s.person.id),
            onTap: () => _toggle(s.person),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: AppSearchField(
            testId: 'field-plan-search',
            label: l10n.plan_search,
            icon: Icons.person_search_rounded,
            onChanged: (v) => setState(() => _search = v),
          ),
        ),
        if (_search.trim().isNotEmpty)
          for (final p
              in (ref
                          .watch(
                            peopleProvider(
                              filter: const AllPeople(),
                              search: _search,
                            ),
                          )
                          .value ??
                      const <Person>[])
                  .take(6))
            _PickRow(
              testId: 'plan-search-${p.id}',
              person: p,
              chosen: _chosen.containsKey(p.id),
              onTap: () => _toggle(p),
            ),

        // 4. This week.
        header(l10n.plan_thisWeek, id: 'section-plan-week'),
        if (_chosen.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(l10n.plan_thisWeekEmpty, style: text.bodyMedium),
          ),
        for (final c in _chosen.values)
          if (_person(c.personId) case final p?)
            _ChoiceCard(
              choice: c,
              person: p,
              days: _view.days,
              today: today,
              note: _noteFor(c),
              onDay: (d) =>
                  setState(() => _chosen[c.personId] = c.copyWith(day: d)),
              onPickTime: () => _pickTime(c),
              onClearTime: () =>
                  setState(() => _chosen[c.personId] = c.copyWith(time: null)),
              onRemove: () => _toggle(p),
            ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: AppButton(
            testId: 'btn-save-weekly-plan',
            label: l10n.plan_save,
            expand: true,
            isLoading: _saving,
            onPressed: _canSave && !_saving ? _save : null,
          ),
        ),
      ],
    );
  }

  static String _reasonText(
    BuildContext context,
    PlanReason r,
    DateTime today, {
    bool spoken = false,
  }) {
    final l10n = context.l10n;
    return switch (r) {
      PlanDateReason(:final date, :final day) => l10n.plan_reasonDate(
        context.dateTitle(date),
        context.followUpDayText(day, today, spoken: spoken),
      ),
      PlanFollowUpReason(:final followUp) => l10n.plan_reasonFollowUp(
        context.followUpWhenText(followUp, today, spoken: spoken),
      ),
      PlanGoalReason(:final status) => context.statusText(status) ?? '',
      PlanFavoriteReason(:final days) => l10n.plan_reasonFavorite(days ~/ 7),
    };
  }
}

/// A plain row with a title, subtitle and buttons.
class _Row extends StatelessWidget {
  const new({
    required this.testId,
    required this.title,
    required this.subtitle,
    required this.actions,
    this.subtitleSpoken,
  });

  final String testId;
  final String title;
  final String subtitle;
  final String? subtitleSpoken;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: AppCard(
        testId: testId,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: text.titleMedium),
            SpokenText(subtitle, spoken: subtitleSpoken, style: text.bodySmall),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.sm,
              children: actions,
            ),
          ],
        ),
      ),
    );
  }
}

/// A person to add to (or remove from) the plan.
class _PickRow extends ConsumerWidget {
  const new({
    required this.testId,
    required this.person,
    required this.chosen,
    required this.onTap,
    this.reason,
    this.reasonSpoken,
  });

  final String testId;
  final Person person;
  final String? reason;
  final String? reasonSpoken;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final name = displayLabel(person);
    final circle = [
      for (final c
          in ref.watch(circlesProvider).value ?? const <CircleWithCount>[])
        if (c.circle.id == person.circleId) c.circle,
    ].firstOrNull;
    final hue = circle == null ? null : accentOf(circle.color);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xxs,
      ),
      child: Semantics(
        selected: chosen,
        button: true,
        label: chosen ? null : context.l10n.plan_add(name),
        child: AppCard(
          testId: testId,
          onTap: onTap,
          child: Row(
            children: [
              PersonAvatar(testId: '$testId-avatar', name: name, hue: hue),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: text.titleMedium),
                    if (reason != null && reason!.isNotEmpty)
                      SpokenText(
                        reason!,
                        spoken: reasonSpoken,
                        style: text.bodySmall,
                      ),
                  ],
                ),
              ),
              Icon(
                chosen
                    ? Icons.check_circle_rounded
                    : Icons.add_circle_outline_rounded,
                color: chosen ? Theme.of(context).colorScheme.primary : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One chosen person: day chips, time, note (F-016).
class _ChoiceCard extends StatelessWidget {
  const new({
    required this.choice,
    required this.person,
    required this.days,
    required this.today,
    required this.note,
    required this.onDay,
    required this.onPickTime,
    required this.onClearTime,
    required this.onRemove,
  });

  final PlanChoice choice;
  final Person person;
  final List<DateTime> days;
  final DateTime today;
  final TextEditingController note;
  final ValueChanged<DateTime> onDay;
  final VoidCallback onPickTime;
  final VoidCallback onClearTime;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final name = displayLabel(person);
    final id = person.id;
    final time = choice.time;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: AppCard(
        testId: 'plan-choice-$id',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(name, style: text.titleMedium)),
                AppButton(
                  testId: 'btn-plan-remove-$id',
                  label: l10n.plan_removeShort,
                  semanticLabel: l10n.plan_remove(name),
                  icon: Icons.close_rounded,
                  variant: AppButtonVariant.text,
                  onPressed: onRemove,
                ),
              ],
            ),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final d in days)
                  AppFilterChip(
                    testId: 'plan-day-$id-${d.weekday}',
                    label: d == today
                        ? l10n.followUp_today
                        : '${DateFormat.E(locale).format(d)} ${d.day}',
                    // ISSUE-016: "Sun 6" is read as "sun six".
                    semanticLabel: d == today
                        ? null
                        : DateFormat.MMMMEEEEd(locale).format(d),
                    selected: choice.day == d,
                    onTap: () => onDay(d),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                AppFilterChip(
                  testId: 'plan-time-$id',
                  label: time == null
                      ? l10n.followUp_addTime
                      : context.dayTimeText(time),
                  icon: Icons.schedule_rounded,
                  selected: time != null,
                  onTap: onPickTime,
                ),
                if (time != null)
                  AppFilterChip(
                    testId: 'plan-time-clear-$id',
                    label: l10n.followUp_noTime,
                    selected: false,
                    onTap: onClearTime,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              testId: 'field-plan-note-$id',
              label: l10n.plan_note,
              controller: note,
            ),
          ],
        ),
      ),
    );
  }
}

/// "Who you connected with last week": collapsed by default, names only,
/// no counts (BR-PLAN-03). Tapping a name adds them to this week.
class _ConnectedLastWeek extends ConsumerWidget {
  const new({
    required this.person,
    required this.isChosen,
    required this.onTap,
  });

  final Person? Function(String id) person;
  final bool Function(String id) isChosen;
  final ValueChanged<Person> onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final ids = ref.watch(contactedLastWeekProvider).value ?? const <String>{};
    final people = [for (final id in ids) ?person(id)]
      ..sort((a, b) => displayLabel(a).compareTo(displayLabel(b)));
    return TestId(
      'plan-connected',
      child: ExpansionTile(
        key: const Key('plan-connected'),
        title: Text(l10n.plan_connected),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        expandedAlignment: Alignment.centerLeft,
        children: [
          if (people.isEmpty)
            Text(l10n.plan_connectedNone)
          else
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final p in people)
                  AppFilterChip(
                    testId: 'plan-connected-${p.id}',
                    label: displayLabel(p),
                    selected: isChosen(p.id),
                    onTap: () => onTap(p),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

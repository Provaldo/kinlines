import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up_rules.dart';
import 'package:kinlines/features/upcoming/domain/upcoming.dart';
import 'package:kinlines/features/upcoming/presentation/upcoming_controller.dart';
import 'package:kinlines/features/upcoming/presentation/upcoming_row.dart';
import 'package:material_ui/material_ui.dart';

/// BR-UP-03: each kind's dot colour, from the (contrast-checked) accent hues.
AccentHue dotHue(DotKind k) => switch (k) {
  DotKind.reconnect => AccentHue.sky,
  DotKind.birthday => AccentHue.rose,
  DotKind.nameDay => AccentHue.violet,
  DotKind.other => AccentHue.amber,
};

/// Upcoming's month calendar (F-021, BR-UP-02): dots per day, tap a day to
/// see its items below the grid.
class UpcomingCalendar extends ConsumerWidget {
  const new({
    required this.month,
    required this.selected,
    required this.onMonth,
    required this.onSelect,
    super.key,
  });

  /// The first of the shown month (UTC midnight).
  final DateTime month;
  final DateTime selected;
  final ValueChanged<DateTime> onMonth;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final items =
        ref.watch(upcomingMonthProvider(month)).value ??
        const <DateTime, List<AgendaEntry>>{};
    final selectedItems =
        ref
            .watch(
              upcomingMonthProvider(
                DateTime.utc(selected.year, selected.month),
              ),
            )
            .value?[selected] ??
        const <AgendaEntry>[];
    final firstWeekday = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final weekdayNames = MaterialLocalizations.of(context).narrowWeekdays;
    final lead = (month.weekday % 7 - firstWeekday + 7) % 7;
    final daysInMonth = DateTime.utc(month.year, month.month + 1, 0).day;
    final cells = [
      for (var i = 0; i < lead; i++) null,
      for (var d = 1; d <= daysInMonth; d++)
        DateTime.utc(month.year, month.month, d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    DateTime shift(int months) =>
        DateTime.utc(month.year, month.month + months);

    return TestId(
      'upcoming-calendar',
      // The month and its arrows stay put while the days scroll.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      DateFormat.yMMMM(locale).format(month),
                      style: text.titleMedium,
                    ),
                  ),
                ),
                AppButton(
                  testId: 'btn-month-today',
                  label: l10n.upcoming_today,
                  variant: AppButtonVariant.text,
                  onPressed: () {
                    onMonth(DateTime.utc(today.year, today.month));
                    onSelect(today);
                  },
                ),
                TestId(
                  'btn-month-prev',
                  child: IconButton(
                    tooltip: l10n.upcoming_monthPrev,
                    icon: Icon(
                      Icons.chevron_left_rounded,
                      semanticLabel: l10n.upcoming_monthPrev,
                    ),
                    onPressed: () => onMonth(shift(-1)),
                  ),
                ),
                TestId(
                  'btn-month-next',
                  child: IconButton(
                    tooltip: l10n.upcoming_monthNext,
                    icon: Icon(
                      Icons.chevron_right_rounded,
                      semanticLabel: l10n.upcoming_monthNext,
                    ),
                    onPressed: () => onMonth(shift(1)),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              // Room for the "+" button over the last row.
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.xxxl + AppSizes.touchTarget,
              ),
              children: [
                GestureDetector(
                  // Swipe for the previous / next month.
                  onHorizontalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (v.abs() < AppSizes.touchTarget) return;
                    onMonth(shift(v < 0 ? 1 : -1));
                  },
                  child: Column(
                    children: [
                      ExcludeSemantics(
                        child: Row(
                          children: [
                            for (var i = 0; i < 7; i++)
                              Expanded(
                                child: Center(
                                  child: Text(
                                    weekdayNames[(firstWeekday + i) % 7],
                                    style: text.labelSmall,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (var r = 0; r < cells.length; r += 7)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final day in cells.sublist(r, r + 7))
                              Expanded(
                                child: day == null
                                    ? const SizedBox.shrink()
                                    : _DayCell(
                                        day: day,
                                        items: items[day] ?? const [],
                                        isToday: day == today,
                                        isSelected: day == selected,
                                        isPast: day.isBefore(today),
                                        onTap: () => onSelect(day),
                                      ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const _Legend(),
                const Divider(height: AppSpacing.xl),
                Semantics(
                  header: true,
                  child: Text(
                    DateFormat.MMMMEEEEd(locale).format(selected),
                    style: text.titleSmall,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (selectedItems.isEmpty)
                  Text(
                    l10n.upcoming_dayEmpty,
                    key: const Key('upcoming-day-empty'),
                    style: text.bodyMedium,
                  )
                else
                  Column(
                    key: const Key('upcoming-day-list'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final row in agendaRows(selectedItems))
                        UpcomingRowCard(row: row),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const new({
    required this.day,
    required this.items,
    required this.isToday,
    required this.isSelected,
    required this.isPast,
    required this.onTap,
  });

  final DateTime day;
  final List<AgendaEntry> items;
  final bool isToday;
  final bool isSelected;
  final bool isPast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final accents = context.tokens.accents;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final kinds = [for (final e in items) dotKindOf(e)];
    final counts = {
      for (final k in DotKind.values)
        if (kinds.where((x) => x == k).length case final n when n > 0) k: n,
    };
    final dayName = DateFormat.MMMMEEEEd(locale).format(day);
    final label = counts.isEmpty
        ? dayName
        : l10n.upcoming_dayItems(
            dayName,
            [
              for (final MapEntry(key: k, value: n) in counts.entries)
                switch (k) {
                  DotKind.reconnect => l10n.upcoming_countReconnects(n),
                  DotKind.birthday => l10n.upcoming_countBirthdays(n),
                  DotKind.nameDay => l10n.upcoming_countNameDays(n),
                  DotKind.other => l10n.upcoming_countOther(n),
                },
            ].join(', '),
          );

    return TestId(
      'day-${dayParam(day)}',
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? colors.primary : null,
                      border: isToday && !isSelected
                          ? Border.all(
                              color: colors.primary,
                              width: AppSizes.outlineSelected,
                            )
                          : null,
                    ),
                    // A fixed circle with room around the number (polish
                    // #31); large text scales down inside it.
                    child: SizedBox.square(
                      dimension: AppSizes.calendarDay,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${day.day}',
                              style: text.bodyMedium?.copyWith(
                                color: isSelected
                                    ? colors.onPrimary
                                    : isPast
                                    ? colors.onSurfaceVariant
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.xxs,
                    children: [
                      // More than 3: only "3+", in the colour of the day's
                      // most frequent kind (BR-UP-02).
                      if (kinds.length > maxDayDots)
                        Text(
                          l10n.upcoming_moreDots(maxDayDots),
                          style: text.labelSmall?.copyWith(
                            color: accents
                                .of(dotHue(_mostFrequent(counts)))
                                .accent,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      else
                        for (final k in kinds)
                          _Dot(color: accents.of(dotHue(k)).accent),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The kind with the most items; ties go to the earlier kind.
DotKind _mostFrequent(Map<DotKind, int> counts) =>
    counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;

class _Dot extends StatelessWidget {
  const new({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: AppSizes.calendarDot,
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}

/// Names the dot colours, so colour is never the only cue (ADR-0013).
class _Legend extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final accents = context.tokens.accents;
    final text = Theme.of(context).textTheme;
    return Wrap(
      key: const Key('upcoming-legend'),
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.xs,
      children: [
        for (final k in DotKind.values)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Dot(color: accents.of(dotHue(k)).accent),
              const SizedBox(width: AppSpacing.xs),
              // Flexible: wraps at 200% Greek instead of overflowing.
              Flexible(
                child: Text(switch (k) {
                  DotKind.reconnect => l10n.upcoming_legendReconnect,
                  DotKind.birthday => l10n.upcoming_legendBirthday,
                  DotKind.nameDay => l10n.upcoming_legendNameDay,
                  DotKind.other => l10n.upcoming_legendOther,
                }, style: text.bodySmall),
              ),
            ],
          ),
      ],
    );
  }
}

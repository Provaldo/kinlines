import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// A row of reminder chips for dates: [Circle default] · Off · On the day ·
/// 1 week before + on the day. [value] null = circle default.
class DateReminderChoice extends StatelessWidget {
  const new({
    required this.testIdPrefix,
    required this.value,
    required this.onChanged,
    this.allowCircleDefault = true,
    super.key,
  });

  final String testIdPrefix;
  final List<int>? value;
  final ValueChanged<List<int>?> onChanged;

  /// False in the circle rules sheet (it *is* the circle default).
  final bool allowCircleDefault;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final options = <(String, String, List<int>?)>[
      if (allowCircleDefault) ('circle', l10n.remind_circleDefault, null),
      ('off', l10n.remind_off, const []),
      ('day', l10n.remind_onDay, const [0]),
      ('week', l10n.remind_weekAndDay, const [7, 0]),
    ];
    return Wrap(
      spacing: AppSpacing.sm,
      children: [
        for (final (id, label, offsets) in options)
          AppFilterChip(
            testId: '$testIdPrefix-$id',
            label: label,
            selected: _same(value, offsets),
            onTap: () => onChanged(offsets),
          ),
      ],
    );
  }

  static bool _same(List<int>? a, List<int>? b) =>
      a == null || b == null ? a == b : listEquals(a, b);
}

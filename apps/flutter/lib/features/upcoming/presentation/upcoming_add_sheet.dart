import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/dates/presentation/date_presentation.dart';
import 'package:material_ui/material_ui.dart';

/// Upcoming's "+" (F-021 change 1): what to add (a reconnect or a date of a
/// kind), then the person picker and that sheet, on [day] when given.
Future<void> showUpcomingAdd(BuildContext context, {DateTime? day}) async {
  // null = a reconnect.
  final choice = await showModalBottomSheet<({DateKind? kind})>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => _AddSheet(day: day),
  );
  if (choice == null || !context.mounted) return;
  context.goNamed(
    RouteNames.upcomingAdd,
    queryParameters: {
      if (choice.kind case final k?) 'what': k.key,
      if (day != null) 'day': dayParam(day),
    },
  );
}

class _AddSheet extends StatelessWidget {
  const new({required this.day});

  final DateTime? day;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final options = <(DateKind?, String, IconData, String)>[
      (null, l10n.followUp_label, Icons.event_repeat_rounded, 'reconnect'),
      for (final k in [
        DateKind.birthday,
        DateKind.nameDay,
        DateKind.anniversary,
        DateKind.custom,
      ])
        (
          k,
          k == DateKind.custom
              ? l10n.upcoming_addOther
              : context.dateKindLabel(k),
          k.icon,
          switch (k) {
            DateKind.birthday => 'birthday',
            DateKind.nameDay => 'name-day',
            DateKind.anniversary => 'anniversary',
            DateKind.custom => 'other',
          },
        ),
    ];
    return TestId(
      'sheet-upcoming-add',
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
                  child: Text(l10n.upcoming_addTitle, style: text.titleMedium),
                ),
                subtitle: day == null
                    ? null
                    : Text(
                        DateFormat.MMMMEEEEd(
                          Localizations.localeOf(context).toLanguageTag(),
                        ).format(day!),
                      ),
              ),
              for (final (kind, label, icon, id) in options)
                TestId(
                  'add-$id',
                  child: ListTile(
                    leading: Icon(icon),
                    title: Text(label),
                    onTap: () => Navigator.of(context).pop((kind: kind)),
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

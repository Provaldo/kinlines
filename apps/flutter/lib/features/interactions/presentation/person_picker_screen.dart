import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/router/app_router.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/dates/presentation/dates_controller.dart';
import 'package:circles/features/dates/presentation/dates_section.dart';
import 'package:circles/features/follow_ups/presentation/follow_up_presentation.dart';
import 'package:circles/features/follow_ups/presentation/follow_up_sheet.dart';
import 'package:circles/features/interactions/domain/interaction_rules.dart';
import 'package:circles/features/interactions/presentation/interaction_presentation.dart';
import 'package:circles/features/interactions/presentation/interactions_controller.dart';
import 'package:circles/features/interactions/presentation/log_interaction_sheet.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:circles/features/people/domain/person_rules.dart';
import 'package:circles/features/people/presentation/people_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// "Who did you talk to?" before logging from the People tab (F-005 AC3/4).
/// Test id: `screen-person-picker`.
class PersonPickerScreen extends ConsumerStatefulWidget {
  const new({
    this.forFollowUp = false,
    this.dateKind,
    this.initialDay,
    super.key,
  });

  /// Picks the person for a follow-up instead of an interaction (F-006).
  final bool forFollowUp;

  /// Add an important date of this kind instead (Upcoming's "+", F-021
  /// change 1).
  final DateKind? dateKind;

  /// The new reconnect's or date's day (from Upcoming's calendar, F-021).
  final DateTime? initialDay;

  @override
  ConsumerState<PersonPickerScreen> createState() => _PickerState();
}

class _PickerState extends ConsumerState<PersonPickerScreen> {
  var _search = '';

  Future<void> _pick(Person person) async {
    final messenger = ScaffoldMessenger.of(context);
    final root = ref.read(rootNavigatorKeyProvider);
    final l10n = context.l10n;
    if (widget.dateKind case final kind?) {
      final dates = await ref
          .read(datesRepositoryProvider)
          .watchDates(person.id)
          .first;
      if (!mounted) return;
      final saved = await editImportantDate(
        context,
        ref,
        personId: person.id,
        dates: dates,
        initialKind: kind,
        initialDay: widget.initialDay,
      );
      if (!saved || !mounted) return;
      context.pop();
      messenger.showSnackBar(appSnackBar(message: l10n.upcoming_dateAdded));
      return;
    }
    if (widget.forFollowUp) {
      final saved = await FollowUpSheet.show(
        context,
        personId: person.id,
        initialDay: widget.initialDay,
      );
      if (saved != true || !mounted) return;
      context.pop();
      messenger.showSnackBar(appSnackBar(message: l10n.followUp_added));
      return;
    }
    final result = await LogInteractionSheet.show(context, personId: person.id);
    if (result != LogSheetResult.saved || !mounted) return;
    context.pop();
    showLoggedWithFollowUpAction(
      messenger,
      root,
      personId: person.id,
      message: l10n.log_saved,
      actionLabel: l10n.followUps_add,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final last = ref.watch(lastContactedMapProvider).value ?? const {};
    final today = ref.watch(todayProvider);
    final people = pickerOrder(
      ref
              .watch(peopleProvider(filter: const AllPeople(), search: _search))
              .value ??
          const <Person>[],
      last,
    );

    return TestId(
      'screen-person-picker',
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.dateKind != null
                ? l10n.picker_titleDate
                : widget.forFollowUp
                ? l10n.picker_titleFollowUp
                : l10n.picker_title,
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: AppTextField(
                testId: 'field-picker-search',
                label: l10n.people_search,
                prefixIcon: Icons.search_rounded,
                autofocus: true,
                onChanged: (v) => setState(() => _search = v),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: people.length,
                itemBuilder: (context, i) {
                  final p = people[i];
                  final when = last[p.id];
                  return PersonTile(
                    testId: 'picker-${p.id}',
                    name: displayLabel(p),
                    subtitle: when == null
                        ? l10n.notContacted
                        : context.rowSinceText(when, today),
                    onTap: () => _pick(p),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

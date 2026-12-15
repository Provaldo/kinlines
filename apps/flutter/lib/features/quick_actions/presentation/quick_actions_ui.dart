import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/app_router.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_up_presentation.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/interactions/presentation/interaction_presentation.dart';
import 'package:kinlines/features/interactions/presentation/interactions_controller.dart';
import 'package:kinlines/features/interactions/presentation/log_interaction_sheet.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';
import 'package:kinlines/features/quick_actions/domain/quick_action.dart';
import 'package:kinlines/features/quick_actions/presentation/quick_action_presentation.dart';
import 'package:kinlines/features/quick_actions/presentation/quick_actions_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Opens [action] for [person]; says so when no app could open it.
Future<void> runQuickAction(
  BuildContext context,
  WidgetRef ref,
  QuickAction action,
  Person person,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final failed = context.l10n.qa_openFailed(action.kind.label(context));
  final opened = await ref
      .read(quickActionsControllerProvider.notifier)
      .launch(action, person, messenger);
  if (opened) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(appSnackBar(message: failed));
}

/// Bar items for [actions] ("Call" / screen readers "Call Ann", AC7).
List<QuickActionItem> quickActionItems(
  BuildContext context,
  WidgetRef ref,
  Person person,
  List<QuickAction> actions,
) {
  final name = displayLabel(person);
  return [
    for (final a in actions)
      QuickActionItem(
        testId: a.kind.testId,
        icon: a.kind.icon,
        label: a.kind.label(context),
        semanticLabel: context.l10n.qa_actionFor(a.kind.label(context), name),
        onTap: () => runQuickAction(context, ref, a, person),
      ),
  ];
}

/// Person page: the actions under the name (F-011). Nothing when there are
/// none.
class PersonQuickActions extends ConsumerWidget {
  const new({required this.person, super.key});

  final Person person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.watch(quickActionsProvider(person.id));
    if (actions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Center(
        child: QuickActionBar(
          items: quickActionItems(context, ref, person, actions),
        ),
      ),
    );
  }
}

/// All of a person's actions in a sheet: long-press on a People row (AC4)
/// and "More" on a Reach out card. [pageContext] is the page under the
/// sheet; the action runs there after the sheet closes.
Future<void> showQuickActionsSheet(BuildContext pageContext, Person person) =>
    showModalBottomSheet<void>(
      context: pageContext,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (sheet) =>
          _QuickActionsSheet(person: person, pageContext: pageContext),
    );

class _QuickActionsSheet extends ConsumerWidget {
  const new({required this.person, required this.pageContext});

  final Person person;
  final BuildContext pageContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final name = displayLabel(person);
    final actions = ref.watch(quickActionsProvider(person.id));
    return TestId(
      'sheet-quick-actions',
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                title: Text(
                  l10n.qa_sheetTitle(name),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (actions.isEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Text(l10n.qa_noActions(name)),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: AppButton(
                    testId: 'btn-qa-add-contact',
                    label: l10n.qa_addContact,
                    icon: Icons.add_rounded,
                    variant: AppButtonVariant.secondary,
                    onPressed: () {
                      Navigator.of(context).pop();
                      if (pageContext.mounted) {
                        unawaited(
                          pageContext.pushNamed(
                            RouteNames.personEdit,
                            pathParameters: {'personId': person.id},
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
              for (final a in actions)
                TestId(
                  a.kind.testId,
                  child: ListTile(
                    leading: Icon(a.kind.icon),
                    title: Text(a.kind.label(context)),
                    subtitle: Text(a.target),
                    onTap: () {
                      Navigator.of(context).pop();
                      if (pageContext.mounted) {
                        unawaited(runQuickAction(pageContext, ref, a, person));
                      }
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _LogChoice { log, edit }

/// Shows "Log this?" when the user comes back from an action (BR-QA-02,
/// AC5). Wraps the app shell, which lives as long as the app.
class LogThisListener extends ConsumerStatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<LogThisListener> createState() => _LogThisListenerState();
}

class _LogThisListenerState extends ConsumerState<LogThisListener> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: _left,
      onPause: _left,
      onResume: () => unawaited(_resumed()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _left() => ref.read(quickActionsControllerProvider.notifier).markLeft();

  Future<void> _resumed() async {
    ref.invalidate(installedActionsProvider);
    final pending = ref
        .read(quickActionsControllerProvider.notifier)
        .takeReturned();
    final root = ref.read(rootNavigatorKeyProvider);
    final context = root.currentContext;
    if (pending == null || context == null || !context.mounted) return;

    final medium = pending.kind.medium;
    final personId = pending.person.id;
    final choice = await showModalBottomSheet<_LogChoice>(
      context: context,
      useRootNavigator: true,
      builder: (sheet) =>
          _LogThisSheet(name: displayLabel(pending.person), medium: medium),
    );
    if (choice == null || !context.mounted) return;
    final l10n = context.l10n;

    var logged = false;
    switch (choice) {
      case _LogChoice.log:
        final now = ref.read(clockProvider).now().toUtc();
        final created = await ref
            .read(interactionsControllerProvider.notifier)
            .create(
              personId,
              InteractionDraft(medium: medium, occurredAt: now),
            );
        if (context.mounted) {
          await offerToCompleteFollowUps(
            context,
            ref,
            personId: personId,
            interactionId: created.id,
          );
        }
        logged = true;
      case _LogChoice.edit:
        logged =
            await LogInteractionSheet.show(
              context,
              personId: personId,
              initialMedium: medium,
            ) ==
            LogSheetResult.saved;
    }
    if (!logged || !pending.messenger.mounted) return;
    showLoggedWithFollowUpAction(
      pending.messenger,
      root,
      personId: personId,
      message: l10n.log_saved,
      actionLabel: l10n.followUps_add,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _LogThisSheet extends StatelessWidget {
  const new({required this.name, required this.medium});

  final String name;
  final Medium medium;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TestId(
      'sheet-log-this',
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.qa_logTitle(medium.key, name),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Chip(
                  avatar: Icon(medium.icon),
                  label: Text(context.mediumLabel(medium)),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  AppButton(
                    testId: 'btn-log-this-not-now',
                    label: l10n.qa_notNow,
                    variant: AppButtonVariant.text,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  AppButton(
                    testId: 'btn-log-this-edit',
                    label: l10n.qa_edit,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => Navigator.of(context).pop(_LogChoice.edit),
                  ),
                  AppButton(
                    testId: 'btn-log-this',
                    label: l10n.qa_log,
                    icon: Icons.check_rounded,
                    onPressed: () => Navigator.of(context).pop(_LogChoice.log),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

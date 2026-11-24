import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/router/app_router.dart';
import 'package:circles/features/reminders/domain/reminders.dart';
import 'package:circles/features/reminders/presentation/reminders_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Whether the OS lets Circles show notifications (re-checked on open).
final FutureProvider<bool> _permittedProvider =
    FutureProvider.autoDispose<bool>(
      (ref) => ref.watch(notificationServiceProvider).isPermitted(),
    );

/// Settings → Reminders (F-007). Test id: `screen-reminder-settings`.
class ReminderSettingsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings =
        ref.watch(reminderSettingsProvider).value ?? const ReminderSettings();
    final permitted = ref.watch(_permittedProvider).value ?? true;
    final controller = ref.read(remindersControllerProvider.notifier);
    final time = TimeOfDay(hour: settings.hour, minute: settings.minute);

    return TestId(
      'screen-reminder-settings',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.reminders_title)),
        body: ListView(
          children: [
            TestId(
              'switch-reminders',
              child: SwitchListTile(
                title: Text(l10n.reminders_enabled),
                subtitle: Text(l10n.reminders_enabledHelp),
                value: settings.enabled,
                onChanged: (v) async {
                  await controller.setEnabled(enabled: v);
                  ref.invalidate(_permittedProvider);
                },
              ),
            ),
            TestId(
              'switch-reach-out-summary',
              child: SwitchListTile(
                title: Text(l10n.reminders_summary),
                subtitle: Text(l10n.reminders_summaryHelp),
                value: settings.enabled && settings.reachOutSummary,
                onChanged: settings.enabled
                    ? (v) =>
                          controller.save(settings.copyWith(reachOutSummary: v))
                    : null,
              ),
            ),
            TestId(
              'reminder-time',
              child: ListTile(
                enabled: settings.enabled,
                leading: const Icon(Icons.schedule_rounded),
                title: Text(l10n.reminders_time),
                subtitle: Text(time.format(context)),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: time,
                  );
                  if (picked != null) {
                    await controller.setTime(picked.hour, picked.minute);
                  }
                },
              ),
            ),
            if (settings.enabled && !permitted)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: AppCard(
                  testId: 'card-permission-off',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.notifications_off_outlined),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              l10n.reminders_permissionOff,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(l10n.reminders_permissionHelp),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        testId: 'btn-allow-notifications',
                        label: l10n.reminders_allow,
                        variant: AppButtonVariant.secondary,
                        onPressed: () async {
                          await ref
                              .read(notificationServiceProvider)
                              .requestPermission();
                          ref.invalidate(_permittedProvider);
                        },
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The in-context explainer before the OS permission prompt (AC7). Call
/// after saving something that reminds; it shows at most once. Uses the root
/// navigator, so it works after the editor sheet has closed.
Future<void> maybeExplainReminderPermission(WidgetRef ref) async {
  final controller = ref.read(remindersControllerProvider.notifier);
  if (!await controller.shouldExplainPermission()) return;
  final context = ref.read(rootNavigatorKeyProvider).currentContext;
  if (context == null || !context.mounted) return;
  final l10n = context.l10n;
  final allow = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      icon: const Icon(Icons.notifications_active_outlined),
      title: Text(l10n.permission_title),
      content: Text(l10n.permission_body),
      actions: [
        AppButton(
          testId: 'btn-permission-not-now',
          label: l10n.permission_notNow,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(dialog).pop(false),
        ),
        AppButton(
          testId: 'btn-permission-allow',
          label: l10n.permission_allow,
          onPressed: () => Navigator.of(dialog).pop(true),
        ),
      ],
    ),
  );
  await controller.answerExplainer(allow: allow ?? false);
}

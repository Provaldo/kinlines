import 'package:circles/app/flavor.dart';
import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/platform/platform_providers.dart';
import 'package:circles/core/router/route_names.dart';
import 'package:circles/features/app_lock/presentation/app_lock_controller.dart';
import 'package:circles/features/app_lock/presentation/lock_labels.dart';
import 'package:circles/features/backup/data/backup_providers.dart';
import 'package:circles/features/backup/presentation/backup_screen.dart';
import 'package:circles/features/circles/presentation/circles_controller.dart';
import 'package:circles/features/people/data/fake_people_seed.dart';
import 'package:circles/features/people/data/people_providers.dart';
import 'package:circles/features/settings/presentation/language_controller.dart';
import 'package:circles/features/settings/presentation/language_screen.dart';
import 'package:circles/features/settings/presentation/phone_region_controller.dart';
import 'package:circles/features/settings/presentation/phone_region_screen.dart';
import 'package:circles/features/tour/presentation/tour_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Settings tab. Test id: `screen-settings`.
class SettingsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isDev = ref.watch(flavorProvider) == Flavor.dev;
    final lock = ref.watch(appLockProvider);
    return TestId(
      'screen-settings',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.settings_title)),
        // A short, fixed list: a Column, so every row is built (screen
        // readers and tests see them all; a lazy ListView drops rows that
        // scroll away at large text sizes).
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TestId(
                'settings-circles',
                child: ListTile(
                  leading: const Icon(Icons.bubble_chart_outlined),
                  title: Text(l10n.settings_circles),
                  subtitle: Text(l10n.settings_circlesSubtitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.goNamed(RouteNames.circles),
                ),
              ),
              TestId(
                'settings-goals',
                child: ListTile(
                  leading: const Icon(Icons.track_changes_rounded),
                  title: Text(l10n.settings_goals),
                  subtitle: Text(l10n.settings_goalsSubtitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.goNamed(RouteNames.contactGoals),
                ),
              ),
              TestId(
                'settings-reminders',
                child: ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: Text(l10n.settings_reminders),
                  subtitle: Text(l10n.settings_remindersSubtitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.goNamed(RouteNames.reminderSettings),
                ),
              ),
              TestId(
                'settings-my-cards',
                child: ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: Text(l10n.settings_myCards),
                  subtitle: Text(l10n.settings_myCardsSubtitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.goNamed(RouteNames.myCards),
                ),
              ),
              TestId(
                'settings-security',
                child: ListTile(
                  leading: const Icon(Icons.lock_outline_rounded),
                  title: Text(l10n.settings_security),
                  subtitle: Text(
                    securitySummary(
                      lock.settings,
                      l10n,
                      biometricsAvailable: lock.biometricsAvailable,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.goNamed(RouteNames.security),
                ),
              ),
              TestId(
                'settings-backup',
                child: ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: Text(l10n.settings_backup),
                  subtitle: Text(
                    lastBackupLabel(
                      context,
                      ref.watch(lastBackupProvider).value,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.goNamed(RouteNames.backup),
                ),
              ),
              TestId(
                'settings-language',
                child: ListTile(
                  leading: const Icon(Icons.translate_rounded),
                  title: Text(l10n.settings_language),
                  subtitle: Text(
                    languageLabel(
                      context,
                      ref.watch(languageSettingProvider).value,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.goNamed(RouteNames.language),
                ),
              ),
              TestId(
                'settings-phone-region',
                child: ListTile(
                  leading: const Icon(Icons.public_rounded),
                  title: Text(l10n.settings_phoneRegion),
                  subtitle: Text(
                    phoneRegionLabel(
                      context,
                      picked: ref.watch(phoneRegionSettingProvider).value,
                      device: ref.watch(deviceRegionProvider).value,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.goNamed(RouteNames.phoneRegion),
                ),
              ),
              // F-014 AC5: replays the tour (sample data, nothing changes).
              TestId(
                'settings-tour',
                child: ListTile(
                  leading: const Icon(Icons.tour_outlined),
                  title: Text(l10n.settings_tour),
                  subtitle: Text(l10n.settings_tourSubtitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => ref.read(tourProvider.notifier).start(),
                ),
              ),
              // Dev build only (environments.md): generated test data.
              if (isDev) ...[
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: SectionHeader(l10n.settings_developer),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: AppButton(
                    testId: 'btn-seed-people',
                    label: l10n.dev_seedPeople,
                    icon: Icons.science_outlined,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _seed(context, ref),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _seed(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final circles = await ref.read(circlesProvider.future);
    final count = await seedFakePeople(
      ref.read(peopleRepositoryProvider),
      circleIds: [for (final c in circles) c.circle.id],
    );
    messenger.showSnackBar(appSnackBar(message: l10n.dev_seeded(count)));
  }
}

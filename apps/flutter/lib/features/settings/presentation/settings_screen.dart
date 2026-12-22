import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/app/flavor.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/app_lock/presentation/app_lock_controller.dart';
import 'package:kinlines/features/app_lock/presentation/lock_labels.dart';
import 'package:kinlines/features/backup/data/backup_providers.dart';
import 'package:kinlines/features/backup/presentation/backup_screen.dart';
import 'package:kinlines/features/circles/data/circles_providers.dart';
import 'package:kinlines/features/circles/presentation/circles_controller.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_methods_controller.dart';
import 'package:kinlines/features/crashes/data/crash_providers.dart';
import 'package:kinlines/features/dates/presentation/dates_controller.dart';
import 'package:kinlines/features/facts/presentation/facts_controller.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:kinlines/features/gift_ideas/presentation/gift_ideas_controller.dart';
import 'package:kinlines/features/goals/presentation/goals_controller.dart';
import 'package:kinlines/features/interactions/presentation/interactions_controller.dart';
import 'package:kinlines/features/people/data/fake_people_seed.dart';
import 'package:kinlines/features/people/data/people_providers.dart';
import 'package:kinlines/features/settings/data/screenshot_sample.dart';
import 'package:kinlines/features/settings/domain/privacy_policy.dart';
import 'package:kinlines/features/settings/presentation/appearance_controller.dart';
import 'package:kinlines/features/settings/presentation/appearance_screen.dart';
import 'package:kinlines/features/settings/presentation/language_controller.dart';
import 'package:kinlines/features/settings/presentation/language_screen.dart';
import 'package:kinlines/features/settings/presentation/phone_region_controller.dart';
import 'package:kinlines/features/settings/presentation/phone_region_screen.dart';
import 'package:kinlines/features/tour/presentation/tour_replay_sheet.dart';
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
              // Polish #16: titles only; the details are behind (i).
              _Row(
                id: 'settings-circles',
                icon: Icons.bubble_chart_outlined,
                title: l10n.settings_circles,
                info: l10n.settings_circlesSubtitle,
                onTap: () => context.goNamed(RouteNames.circles),
              ),
              _Row(
                id: 'settings-goals',
                icon: Icons.track_changes_rounded,
                title: l10n.settings_goals,
                info: l10n.settings_goalsSubtitle,
                onTap: () => context.goNamed(RouteNames.contactGoals),
              ),
              _Row(
                id: 'settings-reminders',
                icon: Icons.notifications_outlined,
                title: l10n.settings_reminders,
                info: l10n.settings_remindersSubtitle,
                onTap: () => context.goNamed(RouteNames.reminderSettings),
              ),
              _Row(
                id: 'settings-my-cards',
                icon: Icons.badge_outlined,
                title: l10n.settings_myCards,
                info: l10n.settings_myCardsSubtitle,
                onTap: () => context.goNamed(RouteNames.myCards),
              ),
              _Row(
                id: 'settings-security',
                icon: Icons.lock_outline_rounded,
                title: l10n.settings_security,
                info: l10n.settings_securityInfo,
                now: securitySummary(
                  lock.settings,
                  l10n,
                  biometricsAvailable: lock.biometricsAvailable,
                ),
                onTap: () => context.goNamed(RouteNames.security),
              ),
              _Row(
                id: 'settings-backup',
                icon: Icons.backup_outlined,
                title: l10n.settings_backup,
                info: l10n.settings_backupInfo,
                now: lastBackupLabel(
                  context,
                  ref.watch(lastBackupProvider).value,
                ),
                onTap: () => context.goNamed(RouteNames.backup),
              ),
              _Row(
                id: 'settings-usage',
                icon: Icons.insights_outlined,
                title: l10n.settings_usage,
                info: l10n.settings_usageInfo,
                onTap: () => context.goNamed(RouteNames.usage),
              ),
              // F-025: only here, never on Reach out.
              _Row(
                id: 'settings-crashes',
                icon: Icons.bug_report_outlined,
                title: l10n.settings_crashes,
                info: l10n.settings_crashesInfo,
                now: l10n.crashes_count(ref.watch(crashEntriesProvider).length),
                onTap: () => context.goNamed(RouteNames.crashes),
              ),
              _Row(
                id: 'settings-language',
                icon: Icons.translate_rounded,
                title: l10n.settings_language,
                info: l10n.settings_languageInfo,
                now: languageLabel(
                  context,
                  ref.watch(languageSettingProvider).value,
                ),
                onTap: () => context.goNamed(RouteNames.language),
              ),
              // F-026: right after Language (owner, 2026-12-22).
              _Row(
                id: 'settings-appearance',
                icon: Icons.palette_outlined,
                title: l10n.settings_appearance,
                info: l10n.settings_appearanceInfo,
                now: appearanceLabel(
                  l10n,
                  ref.watch(currentAppearanceProvider).mode,
                  ref.watch(appColorThemeProvider),
                ),
                onTap: () => context.goNamed(RouteNames.appearance),
              ),
              _Row(
                id: 'settings-phone-region',
                icon: Icons.public_rounded,
                title: l10n.settings_phoneRegion,
                info: l10n.settings_phoneRegionInfo,
                now: phoneRegionLabel(
                  context,
                  picked: ref.watch(phoneRegionSettingProvider).value,
                  device: ref.watch(deviceRegionProvider).value,
                ),
                onTap: () => context.goNamed(RouteNames.phoneRegion),
              ),
              // F-014 AC5, AC10: replays the tour or a part of it (sample
              // data, nothing changes).
              _Row(
                id: 'settings-tour',
                icon: Icons.tour_outlined,
                title: l10n.settings_tour,
                info: l10n.settings_tourSubtitle,
                onTap: () => showTourReplay(context),
              ),
              // M9: the privacy policy, in the browser.
              _Row(
                id: 'settings-privacy',
                icon: Icons.privacy_tip_outlined,
                title: l10n.settings_privacy,
                info: l10n.settings_privacyInfo,
                onTap: () => _openPrivacyPolicy(context, ref),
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
                const SizedBox(height: AppSpacing.sm),
                // M9: invented people for the store screenshots.
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: AppButton(
                    testId: 'btn-dev-screenshot-sample',
                    label: l10n.dev_screenshotSample,
                    icon: Icons.photo_camera_outlined,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _screenshotSample(context, ref),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                // F-025 QA: an uncaught error, recorded like a real one.
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: AppButton(
                    testId: 'btn-dev-test-crash',
                    label: l10n.dev_testCrash,
                    icon: Icons.bug_report_outlined,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => throw StateError('F-025 test crash'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openPrivacyPolicy(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final uri = privacyPolicyUri(Localizations.localeOf(context).languageCode);
    if (await ref.read(launcherProvider).open(uri)) return;
    messenger.showSnackBar(
      appSnackBar(message: l10n.settings_privacyNotOpened(uri.toString())),
    );
  }

  Future<void> _screenshotSample(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final greek = Localizations.localeOf(context).languageCode == 'el';
    final count = await seedScreenshotSample(
      ScreenshotRepositories(
        circles: ref.read(circlesRepositoryProvider),
        people: ref.read(peopleRepositoryProvider),
        facts: ref.read(factsRepositoryProvider),
        dates: ref.read(datesRepositoryProvider),
        interactions: ref.read(interactionsRepositoryProvider),
        followUps: ref.read(followUpsRepositoryProvider),
        giftIdeas: ref.read(giftIdeasRepositoryProvider),
        contactMethods: ref.read(contactMethodsRepositoryProvider),
        goals: ref.read(goalsRepositoryProvider),
      ),
      now: ref.read(clockProvider).now(),
      greek: greek,
    );
    messenger.showSnackBar(appSnackBar(message: l10n.dev_seeded(count)));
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

/// A Settings entry: icon, title, an info button that explains the group
/// (and its current state), and a chevron (polish #16).
class _Row extends StatelessWidget {
  const new({
    required this.id,
    required this.icon,
    required this.title,
    required this.info,
    required this.onTap,
    this.now,
  });

  final String id;
  final IconData icon;
  final String title;
  final String info;
  final String? now;
  final VoidCallback onTap;

  Future<void> _explain(BuildContext context) => showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      key: Key('$id-info-dialog'),
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(info),
          if (now != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              dialog.l10n.settings_infoNow(now!),
              style: Theme.of(dialog).textTheme.bodySmall,
            ),
          ],
        ],
      ),
      actions: [
        AppButton(
          testId: '$id-info-close',
          label: dialog.l10n.common_gotIt,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(dialog).pop(),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => TestId(
    id,
    child: ListTile(
      leading: Icon(icon),
      title: Text(title),
      // (i) at the end of the row, so a tap on the title opens the page.
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TestId(
            '$id-info',
            child: IconButton(
              icon: Icon(
                Icons.info_outline_rounded,
                semanticLabel: context.l10n.settings_info(title),
              ),
              tooltip: context.l10n.settings_info(title),
              onPressed: () => _explain(context),
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
      onTap: onTap,
    ),
  );
}

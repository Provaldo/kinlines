import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/app/app.dart';
import 'package:kinlines/app/flavor.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/router/app_router.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/backup/data/backup_providers.dart';
import 'package:kinlines/features/circles/data/circles_providers.dart';
import 'package:kinlines/features/contact_exchange/presentation/my_cards_controller.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_methods_controller.dart';
import 'package:kinlines/features/crashes/data/crash_log.dart';
import 'package:kinlines/features/crashes/data/crash_providers.dart';
import 'package:kinlines/features/dates/presentation/dates_controller.dart';
import 'package:kinlines/features/export/data/export_providers.dart';
import 'package:kinlines/features/export/domain/export_rules.dart';
import 'package:kinlines/features/facts/presentation/facts_controller.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:kinlines/features/gift_ideas/presentation/gift_ideas_controller.dart';
import 'package:kinlines/features/goals/presentation/goals_controller.dart';
import 'package:kinlines/features/important_people/presentation/links_controller.dart';
import 'package:kinlines/features/interactions/presentation/interactions_controller.dart';
import 'package:kinlines/features/people/data/people_providers.dart';
import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
import 'package:kinlines/features/tour/data/tour_providers.dart';
import 'package:kinlines/features/usage/data/usage_providers.dart';

import 'fake_app_lock.dart';
import 'fake_backup_files.dart';
import 'fake_backup_service.dart';
import 'fake_card_scanner.dart';
import 'fake_circles_repository.dart';
import 'fake_contact_methods_repository.dart';
import 'fake_contacts_source.dart';
import 'fake_dates_repository.dart';
import 'fake_facts_repository.dart';
import 'fake_follow_ups_repository.dart';
import 'fake_gift_ideas_repository.dart';
import 'fake_goals_repository.dart';
import 'fake_interactions_repository.dart';
import 'fake_launcher.dart';
import 'fake_links_repository.dart';
import 'fake_my_cards_repository.dart';
import 'fake_notification_service.dart';
import 'fake_people_repository.dart';
import 'fake_settings_repository.dart';
import 'fake_sharer.dart';
import 'fake_tour.dart';
import 'fake_usage_repository.dart';
import 'fake_usage_sender.dart';

/// Pumps the whole app (router, theme, l10n) on fake repositories.
Future<void> pumpCirclesApp(
  WidgetTester tester, {
  FakePeopleRepository? people,
  FakeCirclesRepository? circles,
  FakeFactsRepository? facts,
  FakeGiftIdeasRepository? giftIdeas,
  FakeLinksRepository? links,
  FakeDatesRepository? dates,
  FakeInteractionsRepository? interactions,
  FakeFollowUpsRepository? followUps,
  FakeSettingsRepository? settings,
  FakeGoalsRepository? goals,
  FakeContactMethodsRepository? contactMethods,
  FakeContactsSource? contactsSource,
  FakeLauncher? launcher,
  FakeMyCardsRepository? myCards,
  FakeSharer? sharer,
  FakeCardScanner? scanner,
  FakeIncomingCards? incoming,
  String? deviceRegion = 'GR',
  FakeNotificationService? notifications,

  /// App lock (F-012): off unless a repository says otherwise.
  FakeLockRepository? lock,
  FakeAuthenticator? authenticator,
  FakePrivacyScreen? privacy,

  /// Backups (F-013).
  FakeBackupService? backup,
  FakeBackupFiles? backupFiles,

  /// Onboarding tour (F-014): already seen unless a repository says otherwise.
  FakeTourRepository? tour,
  FakeTourData? tourData,

  /// Usage counts (F-017).
  FakeUsageRepository? usage,
  FakeUsageSender? usageSender,

  /// What Export reads (F-023); empty by default.
  ExportData? exportData,

  /// The crash log (F-025); an empty one in a temporary folder by default.
  CrashLog? crashLog,

  /// Pins "now" (AC12: dates use the injected clock).
  DateTime? now,

  /// A moving clock (wins over [now]).
  Clock? clock,
  Flavor flavor = Flavor.prod,

  /// Most feature tests start on People; Reach out tests pass its path.
  String initialLocation = RoutePaths.people,
}) async {
  final peopleRepo = people ?? FakePeopleRepository();
  final files = backupFiles ?? FakeBackupFiles();
  if (backupFiles == null) addTearDown(files.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        flavorProvider.overrideWithValue(flavor),
        initialLocationProvider.overrideWithValue(initialLocation),
        circlesRepositoryProvider.overrideWithValue(
          circles ?? FakeCirclesRepository(),
        ),
        peopleRepositoryProvider.overrideWithValue(peopleRepo),
        factsRepositoryProvider.overrideWithValue(
          facts ?? FakeFactsRepository(),
        ),
        giftIdeasRepositoryProvider.overrideWithValue(
          giftIdeas ?? FakeGiftIdeasRepository(),
        ),
        linksRepositoryProvider.overrideWithValue(
          links ?? FakeLinksRepository(peopleRepo),
        ),
        datesRepositoryProvider.overrideWithValue(
          dates ?? FakeDatesRepository(peopleRepo),
        ),
        interactionsRepositoryProvider.overrideWithValue(
          interactions ?? FakeInteractionsRepository(),
        ),
        followUpsRepositoryProvider.overrideWithValue(
          followUps ?? FakeFollowUpsRepository(peopleRepo),
        ),
        goalsRepositoryProvider.overrideWithValue(
          goals ?? FakeGoalsRepository(),
        ),
        contactMethodsRepositoryProvider.overrideWithValue(
          contactMethods ?? FakeContactMethodsRepository(),
        ),
        launcherProvider.overrideWithValue(launcher ?? FakeLauncher()),
        sharerProvider.overrideWithValue(sharer ?? FakeSharer()),
        cardScannerProvider.overrideWithValue(scanner ?? FakeCardScanner()),
        incomingCardsProvider.overrideWithValue(
          incoming ?? FakeIncomingCards(),
        ),
        myCardsRepositoryProvider.overrideWithValue(
          myCards ?? FakeMyCardsRepository(),
        ),
        contactsSourceProvider.overrideWithValue(
          contactsSource ?? FakeContactsSource(),
        ),
        // BR-CONTACT-04: the device is Greek in tests unless said otherwise.
        deviceRegionProvider.overrideWith((ref) async => deviceRegion),
        appVersionProvider.overrideWith((ref) async => '1.2.3 (45)'),
        settingsRepositoryProvider.overrideWithValue(
          settings ?? FakeSettingsRepository(),
        ),
        notificationServiceProvider.overrideWithValue(
          notifications ?? FakeNotificationService(permitted: true),
        ),
        backupServiceProvider.overrideWithValue(backup ?? FakeBackupService()),
        backupFilesProvider.overrideWithValue(files),
        tourRepositoryProvider.overrideWithValue(tour ?? FakeTourRepository()),
        tourDataProvider.overrideWithValue((tourData ?? FakeTourData()).call),
        usageSenderProvider.overrideWithValue(usageSender ?? FakeUsageSender()),
        usageRepositoryProvider.overrideWithValue(
          usage ?? FakeUsageRepository(),
        ),
        crashLogProvider.overrideWithValue(crashLog ?? _tempCrashLog()),
        exportDataProvider.overrideWith(
          (ref) async => exportData ?? const ExportData(),
        ),
        ...appLockOverrides(
          repository: lock,
          authenticator: authenticator,
          privacy: privacy,
        ),
        if (clock != null)
          clockProvider.overrideWithValue(clock)
        else if (now != null)
          clockProvider.overrideWithValue(Clock.fixed(now)),
      ],
      // Searches run at once in tests (no 300 ms wait).
      child: const SearchDebounce(duration: Duration.zero, child: App()),
    ),
  );
  await tester.pumpAndSettle();
}

/// An empty crash log, removed after the test (F-025).
CrashLog _tempCrashLog() {
  final dir = Directory.systemTemp.createTempSync('crash_log');
  addTearDown(() => dir.deleteSync(recursive: true));
  return CrashLog(File('${dir.path}/${CrashLog.fileName}'));
}

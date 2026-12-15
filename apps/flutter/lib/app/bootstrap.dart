import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kinlines/app/app.dart';
import 'package:kinlines/app/flavor.dart';
import 'package:kinlines/app/licenses.dart';
import 'package:kinlines/core/database/database_key_store.dart';
import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/notifications/local_notification_service.dart';
import 'package:kinlines/features/reminders/data/drift_settings_repository.dart';
import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
import 'package:kinlines/features/settings/presentation/language_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Shared entry point for every flavor.
///
/// Opens the encrypted database before the first frame so a broken keystore
/// or missing SQLCipher fails fast instead of mid-session.
Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  registerAssetLicenses();

  final db = await openAppDatabase(
    DatabaseKeyStore(const FlutterSecureStorage()),
  );
  AppLogger.info('bootstrap: database ready (flavor=${flavor.name})');

  // ADR-0014: the picked language, so the first frame is already in it.
  final language = await DriftSettingsRepository(db).watchLanguage().first;

  final notifications = LocalNotificationService();
  final l10n = lookupAppLocalizations(appLocale(language));
  await notifications.init(
    channelName: l10n.notif_channelName,
    channelDescription: l10n.notif_channelDescription,
  );

  runApp(
    ProviderScope(
      overrides: [
        flavorProvider.overrideWithValue(flavor),
        appDatabaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(notifications),
        initialLanguageProvider.overrideWithValue(language),
      ],
      child: const App(),
    ),
  );
}

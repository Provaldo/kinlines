import 'package:circles/app/app.dart';
import 'package:circles/app/flavor.dart';
import 'package:circles/app/licenses.dart';
import 'package:circles/core/database/database_key_store.dart';
import 'package:circles/core/database/database_providers.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/logging/app_logger.dart';
import 'package:circles/core/notifications/local_notification_service.dart';
import 'package:circles/features/reminders/presentation/reminders_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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

  final notifications = LocalNotificationService();
  final l10n = lookupAppLocalizations(appLocale());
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
      ],
      child: const App(),
    ),
  );
}

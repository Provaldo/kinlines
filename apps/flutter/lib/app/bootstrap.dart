import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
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
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/features/crashes/data/crash_log.dart';
import 'package:kinlines/features/crashes/data/crash_providers.dart';
import 'package:kinlines/features/reminders/data/drift_settings_repository.dart';
import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
import 'package:kinlines/features/settings/presentation/appearance_controller.dart';
import 'package:kinlines/features/settings/presentation/language_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Shared entry point for every flavor.
///
/// Opens the encrypted database before the first frame so a broken keystore
/// or missing SQLCipher fails fast instead of mid-session.
///
/// F-025 (ADR-0028): every uncaught error is noted in the crash log first,
/// so even a failure to open the database is there on the next start.
Future<void> bootstrap(Flavor flavor) async {
  // One zone for the binding and the app (else Flutter warns of a mismatch).
  CrashRecorder? recorder;
  await runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      final log = CrashLog(
        File(
          p.join(
            (await getApplicationSupportDirectory()).path,
            CrashLog.fileName,
          ),
        ),
      );
      recorder = _catchErrors(log)..prune();
      await _start(flavor, log, recorder!);
    },
    (error, stack) {
      AppLogger.error('uncaught error (${error.runtimeType})');
      recorder?.record(error, stack);
    },
  );
}

/// F-025: hands framework and platform errors to one [CrashRecorder]; the
/// usual handling (red screen in debug, console) still runs.
CrashRecorder _catchErrors(CrashLog log) {
  final recorder = CrashRecorder(log: log, clock: const Clock());
  final framework = FlutterError.onError;
  FlutterError.onError = (details) {
    recorder.record(details.exception, details.stack);
    framework?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.error('uncaught platform error (${error.runtimeType})');
    recorder.record(error, stack);
    return true;
  };
  return recorder;
}

Future<void> _start(Flavor flavor, CrashLog log, CrashRecorder recorder) async {
  registerAssetLicenses();

  final db = await openAppDatabase(
    DatabaseKeyStore(const FlutterSecureStorage()),
  );
  AppLogger.info('bootstrap: database ready (flavor=${flavor.name})');

  // ADR-0014: the picked language, so the first frame is already in it.
  final settings = DriftSettingsRepository(db);
  final language = await settings.watchLanguage().first;
  // F-026: the picked theme, so the first frame is already in it.
  final appearance = await settings.watchAppearance().first;

  final notifications = LocalNotificationService();
  final l10n = lookupAppLocalizations(appLocale(language));
  await notifications.init(
    channelName: l10n.notif_channelName,
    channelDescription: l10n.notif_channelDescription,
  );

  final container = ProviderContainer(
    overrides: [
      flavorProvider.overrideWithValue(flavor),
      appDatabaseProvider.overrideWithValue(db),
      notificationServiceProvider.overrideWithValue(notifications),
      initialLanguageProvider.overrideWithValue(language),
      initialAppearanceProvider.overrideWithValue(appearance),
      crashLogProvider.overrideWithValue(log),
    ],
  );
  // The version goes with each problem recorded from now on.
  unawaited(
    container
        .read(appVersionProvider.future)
        .then((v) => recorder.appVersion = v),
  );

  runApp(UncontrolledProviderScope(container: container, child: const App()));
}

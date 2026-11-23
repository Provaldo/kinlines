import 'package:circles/app/app.dart';
import 'package:circles/app/flavor.dart';
import 'package:circles/app/licenses.dart';
import 'package:circles/core/database/database_providers.dart';
import 'package:circles/core/logging/app_logger.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shared entry point for every flavor.
///
/// Opens the encrypted database before the first frame so a broken keystore
/// or missing SQLCipher fails fast instead of mid-session.
Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  registerAssetLicenses();

  final container = ProviderContainer(
    overrides: [flavorProvider.overrideWithValue(flavor)],
  );
  final db = await container.read(appDatabaseProvider.future);
  // drift opens lazily; run one query so the key is applied and verified now.
  await db.customSelect('SELECT 1').get();
  AppLogger.info('bootstrap: database ready (flavor=${flavor.name})');

  runApp(UncontrolledProviderScope(container: container, child: const App()));
}

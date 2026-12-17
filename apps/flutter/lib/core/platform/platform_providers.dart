import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/platform/authenticator.dart';
import 'package:kinlines/core/platform/backup_files.dart';
import 'package:kinlines/core/platform/card_scanner.dart';
import 'package:kinlines/core/platform/contacts_source.dart';
import 'package:kinlines/core/platform/flutter_contacts_source.dart';
import 'package:kinlines/core/platform/incoming_cards.dart';
import 'package:kinlines/core/platform/install_key.dart';
import 'package:kinlines/core/platform/launcher.dart';
import 'package:kinlines/core/platform/privacy_screen.dart';
import 'package:kinlines/core/platform/secret_store.dart';
import 'package:kinlines/core/platform/share_plus_sharer.dart';
import 'package:kinlines/core/platform/sharer.dart';
import 'package:kinlines/core/platform/url_launcher_launcher.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'platform_providers.g.dart';

/// The phone's contacts (ADR-0016). Overridden in tests with a fake.
@Riverpod(keepAlive: true)
ContactsSource contactsSource(Ref ref) => const FlutterContactsSource();

/// Opens other apps (ADR-0017). Overridden in tests with a fake.
@Riverpod(keepAlive: true)
Launcher launcher(Ref ref) => const UrlLauncherLauncher();

/// The share sheet (ADR-0019). Overridden in tests with a fake.
@Riverpod(keepAlive: true)
Sharer sharer(Ref ref) => const SharePlusSharer();

/// The QR scanner (ADR-0019). Overridden in tests with a fake.
@Riverpod(keepAlive: true)
CardScanner cardScanner(Ref ref) => const MobileScannerCardScanner();

/// `.vcf` files opened with Circles (ADR-0019). Overridden in tests.
@Riverpod(keepAlive: true)
IncomingCards incomingCards(Ref ref) => ChannelIncomingCards();

/// Fingerprint / face / screen lock (ADR-0020). Overridden in tests.
@Riverpod(keepAlive: true)
Authenticator authenticator(Ref ref) => LocalAuthAuthenticator();

/// Saving, sharing and picking backup files (ADR-0021). Overridden in tests.
@Riverpod(keepAlive: true)
BackupFiles backupFiles(Ref ref) => const ChannelBackupFiles();

/// Hiding content in recent apps (ADR-0020). Overridden in tests.
@Riverpod(keepAlive: true)
PrivacyScreen privacyScreen(Ref ref) => const ChannelPrivacyScreen();

/// The usage-report signing key (ADR-0024). Overridden in tests.
@Riverpod(keepAlive: true)
InstallKey installKey(Ref ref) => const ChannelInstallKey();

/// The platform keystore (ADR-0020). Overridden in tests.
@Riverpod(keepAlive: true)
SecretStore secretStore(Ref ref) =>
    const SecureStorageSecretStore(FlutterSecureStorage());

const _deviceChannel = MethodChannel('app.kinlines/device');

/// The SIM / network country on Android (ADR-0018), e.g. `GR`; null on iOS
/// (no handler) or without a SIM.
Future<String?> readSimCountry() async {
  try {
    return await _deviceChannel.invokeMethod<String>('simCountry');
  } on MissingPluginException {
    return null;
  } on PlatformException catch (e) {
    AppLogger.error('device: SIM country lookup failed', error: e);
    return null;
  }
}

/// The installed app version, e.g. `0.1.0 (1)` (F-017: shown on Your usage
/// and in the shared summary); null when it can't be read. Overridden in
/// tests.
@Riverpod(keepAlive: true)
Future<String?> appVersion(Ref ref) => _deviceString('appVersion');

/// F-025: "Android 16 (API 36)" / "iOS 18.2", or null in tests.
@Riverpod(keepAlive: true)
Future<String?> osVersion(Ref ref) => _deviceString('osVersion');

Future<String?> _deviceString(String method) async {
  try {
    return await _deviceChannel.invokeMethod<String>(method);
  } on MissingPluginException {
    return null;
  } on PlatformException catch (e) {
    AppLogger.error('device: $method lookup failed', error: e);
    return null;
  }
}

/// "Automatic" region for phone numbers (ADR-0018): the SIM / network
/// country, else the device locale's country. Overridden in tests.
@Riverpod(keepAlive: true)
Future<String?> deviceRegion(Ref ref) async =>
    await readSimCountry() ?? PlatformDispatcher.instance.locale.countryCode;

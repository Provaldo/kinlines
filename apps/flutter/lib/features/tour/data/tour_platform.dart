import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:kinlines/core/notifications/notification_service.dart';
import 'package:kinlines/core/platform/authenticator.dart';
import 'package:kinlines/core/platform/backup_files.dart';
import 'package:kinlines/core/platform/card_scanner.dart';
import 'package:kinlines/core/platform/contacts_source.dart';
import 'package:kinlines/core/platform/incoming_cards.dart';
import 'package:kinlines/core/platform/launcher.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/platform/privacy_screen.dart';
import 'package:kinlines/core/platform/secret_store.dart';
import 'package:kinlines/core/platform/sharer.dart';
import 'package:kinlines/features/crashes/data/crash_log.dart';
import 'package:kinlines/features/crashes/data/crash_providers.dart';
import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
import 'package:material_ui/material_ui.dart';

/// The phone as the tour sees it (ADR-0022): nothing reaches the real phone.
/// The tour's pages can't be tapped, but their providers still start, e.g.
/// the app lock would otherwise un-hide the real app in recent apps.
List<Override> tourPlatformOverrides() => [
  launcherProvider.overrideWithValue(const _NoLauncher()),
  sharerProvider.overrideWithValue(const _NoSharer()),
  cardScannerProvider.overrideWithValue(const _NoScanner()),
  incomingCardsProvider.overrideWithValue(const _NoIncomingCards()),
  contactsSourceProvider.overrideWithValue(const _NoContacts()),
  authenticatorProvider.overrideWithValue(const _NoAuthenticator()),
  backupFilesProvider.overrideWithValue(const _NoBackupFiles()),
  privacyScreenProvider.overrideWithValue(const _NoPrivacyScreen()),
  secretStoreProvider.overrideWithValue(_MemorySecretStore()),
  notificationServiceProvider.overrideWithValue(const _NoNotifications()),
  crashLogProvider.overrideWithValue(const CrashLog.none()),
];

class _NoLauncher implements Launcher {
  const new();

  @override
  Future<bool> canOpen(Uri uri) async => false;

  @override
  Future<bool> open(Uri uri) async => false;
}

class _NoSharer implements Sharer {
  const new();

  @override
  Future<void> shareCard({
    required String vcard,
    required String fileName,
    required String text,
  }) async {}
}

class _NoScanner implements CardScanner {
  const new();

  @override
  Widget build({
    required ValueChanged<String> onScan,
    required VoidCallback onDenied,
    required Widget denied,
  }) => denied;
}

class _NoIncomingCards implements IncomingCards {
  const new();

  @override
  Future<String?> initial() async => null;

  @override
  Stream<String> get received => const Stream.empty();
}

class _NoContacts implements ContactsSource {
  const new();

  @override
  Future<ContactsAccess> access() async => ContactsAccess.notAsked;

  @override
  Future<ContactsAccess> requestAccess() async => ContactsAccess.notAsked;

  @override
  Future<void> openSettings() async {}

  @override
  Future<List<PhoneContactSummary>> list() async => const [];

  @override
  Future<PhoneContact?> get(String id) async => null;
}

class _NoAuthenticator implements Authenticator {
  const new();

  @override
  Future<bool> biometricsAvailable() async => false;

  @override
  Future<bool> hasScreenLock() async => false;

  @override
  Future<AuthOutcome> authenticate({
    required String reason,
    required bool biometricOnly,
  }) async => AuthOutcome.unavailable;
}

class _NoBackupFiles implements BackupFiles {
  const new();

  @override
  Future<Directory> workDir() =>
      throw UnsupportedError('no backups during the tour');

  @override
  Future<bool> saveAs(File file, String name) async => false;

  @override
  Future<void> share(File file, String name) async {}

  @override
  Future<void> shareAll(List<SharedFile> files) async {}

  @override
  Future<File?> pick() async => null;
}

class _NoPrivacyScreen implements PrivacyScreen {
  const new();

  @override
  Future<void> setHidden({required bool hidden}) async {}
}

class _MemorySecretStore implements SecretStore {
  final _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);
}

/// Permission "granted", so no page shows a permission banner.
class _NoNotifications implements NotificationService {
  const new();

  @override
  Stream<String> get taps => const Stream.empty();

  @override
  Future<String?> launchPayload() async => null;

  @override
  Future<bool> isPermitted() async => true;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> replaceAll(List<ScheduledNotification> notifications) async {}
}

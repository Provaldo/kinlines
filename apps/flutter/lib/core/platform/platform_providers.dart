import 'dart:ui';

import 'package:circles/core/logging/app_logger.dart';
import 'package:circles/core/platform/card_scanner.dart';
import 'package:circles/core/platform/contacts_source.dart';
import 'package:circles/core/platform/flutter_contacts_source.dart';
import 'package:circles/core/platform/incoming_cards.dart';
import 'package:circles/core/platform/launcher.dart';
import 'package:circles/core/platform/share_plus_sharer.dart';
import 'package:circles/core/platform/sharer.dart';
import 'package:circles/core/platform/url_launcher_launcher.dart';
import 'package:flutter/services.dart';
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

const _deviceChannel = MethodChannel('app.circles/device');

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

/// "Automatic" region for phone numbers (ADR-0018): the SIM / network
/// country, else the device locale's country. Overridden in tests.
@Riverpod(keepAlive: true)
Future<String?> deviceRegion(Ref ref) async =>
    await readSimCountry() ?? PlatformDispatcher.instance.locale.countryCode;

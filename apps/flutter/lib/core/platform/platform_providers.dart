import 'dart:ui';

import 'package:circles/core/platform/contacts_source.dart';
import 'package:circles/core/platform/flutter_contacts_source.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'platform_providers.g.dart';

/// The phone's contacts (ADR-0016). Overridden in tests with a fake.
@Riverpod(keepAlive: true)
ContactsSource contactsSource(Ref ref) => const FlutterContactsSource();

/// The phone's region (ISO 3166, e.g. `GR`) for numbers without a country
/// code (BR-CONTACT-04): the country of the device locale. Null when the
/// locale has none; numbers are then compared by digits.
@Riverpod(keepAlive: true)
String? phoneRegion(Ref ref) => PlatformDispatcher.instance.locale.countryCode;

import 'dart:io';

import 'package:flutter_contacts/flutter_contacts.dart' as fc;
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/platform/contacts_source.dart';
import 'package:kinlines/core/utils/text_normalize.dart';

/// [ContactsSource] on `flutter_contacts` (ADR-0016). Read-only: no write
/// API of the package is called.
class FlutterContactsSource implements ContactsSource {
  const new();

  /// Account types messaging apps give their raw contacts (ADR-0016 spike).
  static const Map<String, PhoneApp> _appAccounts = {
    'com.whatsapp': PhoneApp.whatsapp,
    'com.whatsapp.w4b': PhoneApp.whatsapp,
    'com.viber.voip': PhoneApp.viber,
    'org.thoughtcrime.securesms': PhoneApp.signal,
    'org.telegram.messenger': PhoneApp.telegram,
  };

  static const _phoneMime = 'vnd.android.cursor.item/phone_v2';

  static ContactsAccess _access(fc.PermissionStatus s) => switch (s) {
    fc.PermissionStatus.granted || fc.PermissionStatus.limited => .granted,
    fc.PermissionStatus.notDetermined => .notAsked,
    fc.PermissionStatus.denied => .denied,
    fc.PermissionStatus.permanentlyDenied ||
    fc.PermissionStatus.restricted => .blocked,
  };

  @override
  Future<ContactsAccess> access() async =>
      _access(await fc.FlutterContacts.permissions.check(.read));

  @override
  Future<ContactsAccess> requestAccess() async =>
      _access(await fc.FlutterContacts.permissions.request(.read));

  @override
  Future<void> openSettings() => fc.FlutterContacts.permissions.openSettings();

  @override
  Future<List<PhoneContactSummary>> list() async {
    final contacts = await fc.FlutterContacts.getAll(
      properties: {fc.ContactProperty.name, fc.ContactProperty.phone},
    );
    final summaries = [
      for (final c in contacts)
        if (c.id != null && (c.displayName?.trim().isNotEmpty ?? false))
          PhoneContactSummary(
            id: c.id!,
            displayName: c.displayName!.trim(),
            firstNumber: c.phones.firstOrNull?.number,
          ),
    ];
    final keys = {
      for (final s in summaries) s.id: normalizeText(s.displayName),
    };
    return summaries..sort((a, b) => keys[a.id]!.compareTo(keys[b.id]!));
  }

  @override
  Future<PhoneContact?> get(String id) async {
    try {
      final c = await fc.FlutterContacts.get(
        id,
        properties: {
          fc.ContactProperty.name,
          fc.ContactProperty.phone,
          fc.ContactProperty.email,
          fc.ContactProperty.event,
          if (Platform.isAndroid) ...[
            fc.ContactProperty.identifiers,
            fc.ContactProperty.debugData,
          ],
        },
      );
      if (c == null) return null;
      final birthday = c.events
          .where((e) => e.label.label == fc.EventLabel.birthday)
          .firstOrNull;
      return PhoneContact(
        id: id,
        displayName: c.displayName ?? '',
        firstName: c.name?.first,
        lastName: c.name?.last,
        nickname: c.name?.nickname,
        numbers: [
          for (final p in c.phones)
            PhoneNumber(
              p.number,
              label: _phoneLabel(p.label.label),
              isPrimary: p.isPrimary ?? false,
            ),
        ],
        emails: [
          for (final e in c.emails)
            PhoneEmail(
              e.address,
              label: _emailLabel(e.label.label),
              isPrimary: e.isPrimary ?? false,
            ),
        ],
        apps: _apps(c),
        birthday: birthday == null
            ? null
            : (month: birthday.month, day: birthday.day, year: birthday.year),
      );
    } on Object catch (e) {
      // Deleted contact or revoked access. No contact data in the log.
      AppLogger.error('contacts: reading a contact failed', error: e);
      return null;
    }
  }

  /// Apps linked to the contact → the number of each app's raw contact.
  static Map<PhoneApp, String?> _apps(fc.Contact c) {
    final rawToApp = <String, PhoneApp>{};
    final apps = <PhoneApp, String?>{};
    for (final raw
        in c.android?.identifiers?.rawContacts ?? const <fc.RawContact>[]) {
      final app = _appAccounts[raw.account?.type];
      if (app == null) continue;
      apps.putIfAbsent(app, () => null);
      if (raw.rawContactId case final String rawId) rawToApp[rawId] = app;
    }
    // Only via debugData (Android); without it apps follow the mobile number.
    final Object? phoneRows = c.android?.debugData?[_phoneMime];
    if (phoneRows is List<Object?>) {
      for (final row in phoneRows.whereType<Map<Object?, Object?>>()) {
        final app = rawToApp['${row['raw_contact_id']}'];
        final number = row['data1'];
        if (app != null && number is String && apps[app] == null) {
          apps[app] = number;
        }
      }
    }
    return apps;
  }

  static PhoneLabel _phoneLabel(fc.PhoneLabel l) => switch (l) {
    fc.PhoneLabel.mobile ||
    fc.PhoneLabel.iPhone ||
    fc.PhoneLabel.workMobile => .mobile,
    fc.PhoneLabel.home || fc.PhoneLabel.homeFax => .home,
    fc.PhoneLabel.work ||
    fc.PhoneLabel.workFax ||
    fc.PhoneLabel.companyMain ||
    fc.PhoneLabel.workPager ||
    fc.PhoneLabel.main => .work,
    _ => .other,
  };

  static PhoneLabel _emailLabel(fc.EmailLabel l) => switch (l) {
    fc.EmailLabel.home => .home,
    fc.EmailLabel.work => .work,
    _ => .other,
  };
}

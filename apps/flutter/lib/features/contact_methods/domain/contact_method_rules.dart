import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/domain/phone_regions.dart';

const maxMethodValueLength = 200;
const maxMethodLabelLength = 40;

enum ContactMethodError {
  required,
  invalidPhone,
  invalidEmail,
  invalidHandle,
  labelRequired,
  tooLong,
}

final _phoneChars = RegExp(r'^\+?[0-9 ()\-./]+$');
final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _telegramUser = RegExp(r'^@?[A-Za-z][A-Za-z0-9_]{3,31}$');

/// Digits a valid number has (E.164 allows up to 15).
bool _isPhone(String v) {
  if (!_phoneChars.hasMatch(v)) return false;
  final digits = v.replaceAll(RegExp('[^0-9]'), '').length;
  return digits >= 3 && digits <= 15;
}

/// Checks one method of the person form; null when valid.
ContactMethodError? validateContactMethod(ContactMethodDraft d) {
  final value = d.value.trim();
  final label = d.label?.trim() ?? '';
  if (value.length > maxMethodValueLength ||
      label.length > maxMethodLabelLength) {
    return ContactMethodError.tooLong;
  }
  if (value.isEmpty) {
    // Number apps without a value use the primary mobile (F-010).
    return d.kind.usesNumber ? null : ContactMethodError.required;
  }
  return switch (d.kind) {
    ContactKind.phone ||
    ContactKind.whatsapp ||
    ContactKind.viber ||
    ContactKind.signal => _isPhone(value) ? null : .invalidPhone,
    ContactKind.telegram =>
      _isPhone(value) || _telegramUser.hasMatch(value) ? null : .invalidHandle,
    ContactKind.email => _email.hasMatch(value) ? null : .invalidEmail,
    ContactKind.other => label.isEmpty ? .labelRequired : null,
    ContactKind.instagram ||
    ContactKind.messenger ||
    ContactKind.facebook ||
    ContactKind.linkedin => null,
  };
}

/// Cleans drafts before saving: trims, keeps labels only where they mean
/// something, strips the `@` of Telegram usernames, and leaves exactly one
/// primary phone and one primary email (the first marked, else the first).
List<ContactMethodDraft> cleanMethods(List<ContactMethodDraft> drafts) {
  final primaryTaken = <ContactKind>{};
  final hasMarked = {
    for (final d in drafts)
      if (d.isPrimary && d.kind.hasPrimary) d.kind,
  };
  return [
    for (final d in drafts)
      () {
        var value = d.value.trim();
        if (d.kind == ContactKind.telegram && value.startsWith('@')) {
          value = value.substring(1);
        }
        final label = d.label?.trim();
        final keepsLabel = d.kind.hasPrimary || d.kind == ContactKind.other;
        final primary =
            d.kind.hasPrimary &&
            !primaryTaken.contains(d.kind) &&
            (d.isPrimary || !hasMarked.contains(d.kind));
        if (primary) primaryTaken.add(d.kind);
        return d.copyWith(
          value: value,
          label: keepsLabel && label != null && label.isNotEmpty ? label : null,
          isPrimary: primary,
        );
      }(),
  ];
}

/// BR-CONTACT-04: [input] in E.164 (`+306912345678`), using [region] (ISO
/// 3166, e.g. `GR`) for numbers without a country code. Null when it isn't a
/// number or the region is unknown.
String? toE164(String input, {String? region}) {
  final trimmed = input.trim();
  if (!_phoneChars.hasMatch(trimmed)) return null;
  final digits = trimmed.replaceAll(RegExp('[^0-9]'), '');
  final r = region?.toUpperCase();

  String? international(String d) =>
      d.length >= 7 && d.length <= 15 ? '+$d' : null;

  if (trimmed.startsWith('+')) {
    // "+44 (0)20…": a bracketed trunk 0 after the country code isn't dialled.
    final cleaned = trimmed
        .replaceAll('(0)', '')
        .replaceAll(RegExp('[^0-9]'), '');
    return international(cleaned);
  }
  if (nanpRegions.contains(r) && digits.startsWith('011')) {
    return international(digits.substring(3));
  }
  if (digits.startsWith('00')) return international(digits.substring(2));

  final info = phoneRegions[r];
  if (info == null) return null;
  var national = digits;
  final trunk = info.trunk;
  if (trunk != null && national.startsWith(trunk)) {
    national = national.substring(trunk.length);
  }
  if (national.length < 4) return null;
  return international('${info.code}$national');
}

/// What two numbers are compared by (BR-CONTACT-03/04): E.164 when it can be
/// worked out, else the digits.
String phoneKey(String input, {String? region}) =>
    toE164(input, region: region) ?? input.replaceAll(RegExp('[^0-9+]'), '');

/// The number a number-based chat app uses (F-010): its own value, else the
/// primary mobile number, else the first mobile (unlabelled numbers count as
/// mobile). Null for a Telegram username or when there's no mobile.
String? numberFor(ContactMethod app, List<ContactMethod> all) {
  if (!app.kind.usesNumber) return null;
  if (app.value.isNotEmpty) return _isPhone(app.value) ? app.value : null;
  final mobiles = [
    for (final m in all)
      if (m.kind == ContactKind.phone &&
          (m.label == null || m.label == MethodLabel.mobile.key))
        m,
  ];
  return (mobiles.where((m) => m.isPrimary).firstOrNull ?? mobiles.firstOrNull)
      ?.value;
}

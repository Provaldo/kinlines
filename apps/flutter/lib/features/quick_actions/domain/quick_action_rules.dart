import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method_rules.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/quick_actions/domain/quick_action.dart';

QuickActionKind? _appKind(ContactKind k) => switch (k) {
  ContactKind.whatsapp => QuickActionKind.whatsapp,
  ContactKind.viber => QuickActionKind.viber,
  ContactKind.signal => QuickActionKind.signal,
  ContactKind.telegram => QuickActionKind.telegram,
  ContactKind.instagram => QuickActionKind.instagram,
  ContactKind.messenger => QuickActionKind.messenger,
  ContactKind.facebook => QuickActionKind.facebook,
  ContactKind.linkedin => QuickActionKind.linkedin,
  ContactKind.phone || ContactKind.email || ContactKind.other => null,
};

/// BR-QA-01: the actions for a person with [methods], given the apps that
/// can be opened ([installed]) and their [preferred] ways (F-008). One per
/// kind; preferred first, then [QuickActionKind] order.
///
/// Numbers go international with [region] (BR-CONTACT-04). Call / SMS fall
/// back to the number as entered (the dialer understands it); chat apps need
/// the international form and are left out without it.
List<QuickAction> availableActions({
  required List<ContactMethod> methods,
  required Set<QuickActionKind> installed,
  required String? region,
  List<Medium> preferred = const [],
}) {
  ContactMethod? primaryOf(ContactKind kind) {
    final all = methods.where((m) => m.kind == kind);
    return all.where((m) => m.isPrimary).firstOrNull ?? all.firstOrNull;
  }

  final targets = <QuickActionKind, String>{};
  if (primaryOf(ContactKind.phone) case final phone?) {
    final number = toE164(phone.value, region: region) ?? phone.value.trim();
    targets[QuickActionKind.call] = number;
    targets[QuickActionKind.sms] = number;
  }
  if (primaryOf(ContactKind.email) case final email?) {
    targets[QuickActionKind.email] = email.value.trim();
  }
  for (final m in methods) {
    final kind = _appKind(m.kind);
    if (kind == null || targets.containsKey(kind)) continue;
    if (m.kind.usesNumber) {
      final number = numberFor(m, methods);
      if (number != null) {
        final e164 = toE164(number, region: region);
        if (e164 != null) targets[kind] = e164;
      } else if (m.kind == ContactKind.telegram && m.value.isNotEmpty) {
        targets[kind] = m.value; // a username
      }
    } else if (m.value.trim().isNotEmpty) {
      targets[kind] = m.value.trim();
    }
  }

  final actions = [
    for (final kind in QuickActionKind.values)
      if (targets[kind] case final target? when installed.contains(kind))
        QuickAction(
          kind: kind,
          target: target,
          preferred: preferred.contains(kind.medium),
        ),
  ];
  return [
    ...actions.where((a) => a.preferred),
    ...actions.where((a) => !a.preferred),
  ];
}

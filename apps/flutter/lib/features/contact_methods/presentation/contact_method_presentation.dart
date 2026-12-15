import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method_rules.dart';
import 'package:material_ui/material_ui.dart';

/// Generic icons only: never an app's logo (F-011 UX).
extension ContactKindPresentation on ContactKind {
  IconData get icon => switch (this) {
    ContactKind.phone => Icons.phone_outlined,
    ContactKind.email => Icons.mail_outline_rounded,
    ContactKind.whatsapp ||
    ContactKind.viber ||
    ContactKind.signal ||
    ContactKind.telegram ||
    ContactKind.messenger => Icons.chat_bubble_outline_rounded,
    ContactKind.instagram => Icons.photo_camera_outlined,
    ContactKind.facebook => Icons.groups_outlined,
    ContactKind.linkedin => Icons.work_outline_rounded,
    ContactKind.other => Icons.link_rounded,
  };

  String label(BuildContext context) {
    final l10n = context.l10n;
    return switch (this) {
      ContactKind.phone => l10n.contactKind_phone,
      ContactKind.email => l10n.contactKind_email,
      ContactKind.whatsapp => l10n.contactKind_whatsapp,
      ContactKind.viber => l10n.contactKind_viber,
      ContactKind.signal => l10n.contactKind_signal,
      ContactKind.telegram => l10n.contactKind_telegram,
      ContactKind.instagram => l10n.contactKind_instagram,
      ContactKind.messenger => l10n.contactKind_messenger,
      ContactKind.facebook => l10n.contactKind_facebook,
      ContactKind.linkedin => l10n.contactKind_linkedin,
      ContactKind.other => l10n.contactKind_other,
    };
  }
}

extension MethodLabelPresentation on MethodLabel {
  String label(BuildContext context) {
    final l10n = context.l10n;
    return switch (this) {
      MethodLabel.mobile => l10n.contactLabel_mobile,
      MethodLabel.home => l10n.contactLabel_home,
      MethodLabel.work => l10n.contactLabel_work,
      MethodLabel.other => l10n.contactLabel_other,
    };
  }
}

extension ContactMethodErrorText on ContactMethodError {
  String text(BuildContext context) {
    final l10n = context.l10n;
    return switch (this) {
      ContactMethodError.required => l10n.contact_errorRequired,
      ContactMethodError.invalidPhone => l10n.contact_errorPhone,
      ContactMethodError.invalidEmail => l10n.contact_errorEmail,
      ContactMethodError.invalidHandle => l10n.contact_errorHandle,
      ContactMethodError.labelRequired => l10n.contact_errorLabel,
      ContactMethodError.tooLong => l10n.form_errorTooLong(
        maxMethodValueLength,
      ),
    };
  }
}

/// The text under a method: "Mobile · Primary", "WhatsApp", "Blog".
String methodCaption(BuildContext context, ContactMethod m) {
  final l10n = context.l10n;
  return [
    if (m.kind.hasPrimary)
      MethodLabel.fromKey(m.label)?.label(context) ?? m.kind.label(context)
    else if (m.kind == ContactKind.other)
      m.label ?? m.kind.label(context)
    else
      m.kind.label(context),
    if (m.isPrimary) l10n.contact_primary,
  ].join(' · ');
}

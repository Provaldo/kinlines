import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_method_presentation.dart';
import 'package:kinlines/features/quick_actions/domain/quick_action.dart';
import 'package:material_ui/material_ui.dart';

/// Generic icons and names only, never an app's logo (F-011 UX).
extension QuickActionKindUi on QuickActionKind {
  ContactKind? get _contactKind => switch (this) {
    QuickActionKind.call || QuickActionKind.sms => null,
    QuickActionKind.email => ContactKind.email,
    QuickActionKind.facebook => ContactKind.facebook,
    QuickActionKind.instagram => ContactKind.instagram,
    QuickActionKind.linkedin => ContactKind.linkedin,
    QuickActionKind.messenger => ContactKind.messenger,
    QuickActionKind.signal => ContactKind.signal,
    QuickActionKind.telegram => ContactKind.telegram,
    QuickActionKind.viber => ContactKind.viber,
    QuickActionKind.whatsapp => ContactKind.whatsapp,
  };

  IconData get icon => switch (this) {
    QuickActionKind.call => Icons.phone_outlined,
    QuickActionKind.sms => Icons.sms_outlined,
    _ => _contactKind!.icon,
  };

  String label(BuildContext context) => switch (this) {
    QuickActionKind.call => context.l10n.qa_call,
    QuickActionKind.sms => context.l10n.qa_sms,
    QuickActionKind.email => context.l10n.qa_email,
    _ => _contactKind!.label(context),
  };
}

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method_rules.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_method_presentation.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_methods_controller.dart';
import 'package:material_ui/material_ui.dart';

/// "Contact" on a person page (F-010): numbers, emails and apps as entered
/// (BR-CONTACT-04). Long-press copies; tap is the quick action (F-011).
class ContactSection extends ConsumerWidget {
  const new({required this.personId, required this.onAdd, super.key});

  final String personId;

  /// Opens the person form, where methods are edited.
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final methods =
        ref.watch(contactMethodsProvider(personId)).value ??
        const <ContactMethod>[];
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          l10n.contact_title,
          action: AppButton(
            testId: 'btn-add-contact',
            label: l10n.contact_add,
            icon: Icons.add_rounded,
            variant: AppButtonVariant.text,
            onPressed: onAdd,
          ),
        ),
        if (methods.isEmpty)
          Text(
            l10n.contact_empty,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: muted),
          ),
        for (final m in methods) _MethodTile(method: m, all: methods),
      ],
    );
  }
}

class _MethodTile extends StatelessWidget {
  const new({required this.method, required this.all});

  final ContactMethod method;
  final List<ContactMethod> all;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // An app without its own value shows the number it uses (F-010).
    final appNumber = method.value.isEmpty ? numberFor(method, all) : null;
    final title = method.value.isNotEmpty
        ? method.value
        : appNumber == null
        ? l10n.contact_noMobile
        : l10n.contact_usesNumber(appNumber);
    final copyText = method.value.isNotEmpty ? method.value : appNumber;

    return TestId(
      'contact-${method.id}',
      child: Semantics(
        onLongPressHint: copyText == null ? null : l10n.contact_copyHint,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(method.kind.icon),
          title: Text(title),
          subtitle: Text(methodCaption(context, method)),
          onLongPress: copyText == null
              ? null
              : () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(ClipboardData(text: copyText));
                  messenger
                    ..hideCurrentSnackBar()
                    ..showSnackBar(appSnackBar(message: l10n.contact_copied));
                },
        ),
      ),
    );
  }
}

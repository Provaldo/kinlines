import 'dart:math' as math;

import 'package:circles/core/design_system/components/app_button.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom padding for a bottom sheet's content: above the keyboard when it's
/// open, otherwise above the system navigation bar (edge-to-edge since
/// Android 15; `useSafeArea` leaves the bottom to the sheet). Phone check
/// 2026-12-01: Save sat under the navigation buttons.
EdgeInsets sheetInsets(BuildContext context) => EdgeInsets.only(
  bottom: math.max(
    MediaQuery.viewInsetsOf(context).bottom,
    MediaQuery.viewPaddingOf(context).bottom,
  ),
);

/// "Discard changes?": true when the user chose Discard.
Future<bool> askDiscardChanges(BuildContext context) async {
  final l10n = context.l10n;
  final discard = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(l10n.form_discardTitle),
      actions: [
        AppButton(
          testId: 'btn-keep-editing',
          label: l10n.form_keepEditing,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(dialog).pop(false),
        ),
        AppButton(
          testId: 'btn-discard',
          label: l10n.form_discard,
          variant: AppButtonVariant.destructive,
          onPressed: () => Navigator.of(dialog).pop(true),
        ),
      ],
    ),
  );
  return discard ?? false;
}

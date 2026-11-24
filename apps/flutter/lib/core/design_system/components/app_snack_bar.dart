import 'package:material_ui/material_ui.dart';

/// The app's snackbar: one line and at most one button (Undo, Add
/// follow-up…). It has a close icon (theme), closes by itself after Flutter's
/// default 4 s and when the tab changes (HomeShell). With TalkBack /
/// VoiceOver on, Flutter keeps snackbars that have a button until dismissed,
/// so screen-reader users aren't rushed. Use this instead of `SnackBar(...)`
/// (check_rules: no-raw-snackbar).
SnackBar appSnackBar({
  required String message,
  String? actionLabel,
  String? actionId,
  VoidCallback? onAction,
}) {
  assert(
    (actionLabel == null) == (onAction == null) &&
        (actionId == null) == (onAction == null),
    'actionLabel, actionId and onAction go together',
  );
  return SnackBar(
    content: Text(message),
    // Flutter keeps snackbars with an action open forever by default.
    persist: false,
    action: onAction == null
        ? null
        : SnackBarAction(
            key: Key(actionId!),
            label: actionLabel!,
            onPressed: onAction,
          ),
  );
}

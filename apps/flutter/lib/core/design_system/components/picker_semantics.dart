import 'package:material_ui/material_ui.dart';

/// `builder:` for `showDatePicker` / `showTimePicker`. The app theme makes
/// tooltips visual only (ISSUE-015), but Flutter's own pickers name their
/// icon buttons (month arrows, keyboard toggle) only by tooltip, so inside a
/// picker tooltips stay spoken. TalkBack reads them in the phone's language.
Widget keepTooltipSemantics(BuildContext context, Widget? child) =>
    TooltipTheme(
      data: TooltipTheme.of(context).copyWith(excludeFromSemantics: false),
      child: child!,
    );

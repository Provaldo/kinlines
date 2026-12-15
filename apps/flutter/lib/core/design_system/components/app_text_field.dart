import 'package:flutter/services.dart';
import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:material_ui/material_ui.dart';

/// The only text input in the app. Test id pattern: `field-<name>`.
/// Styling comes from the theme's InputDecorationTheme (tokens).
class AppTextField extends StatelessWidget {
  const new({
    required this.testId,
    required this.label,
    this.controller,
    this.errorText,
    this.helperText,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.multiline = false,
    this.maxLength,
    this.enabled = true,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.sentences,
    this.prefixIcon,
    this.numeric = false,
    this.keyboardType,
    super.key,
  });

  final String testId;
  final String label;
  final TextEditingController? controller;

  /// Shown below the field and announced by screen readers.
  final String? errorText;
  final String? helperText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final bool multiline;

  /// Hard limit (characters are blocked beyond it); no counter is shown.
  final int? maxLength;
  final bool enabled;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;

  /// E.g. a search icon.
  final IconData? prefixIcon;

  /// Digits only (number keyboard).
  final bool numeric;

  /// Overrides the keyboard (e.g. phone, email address).
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) => TestId(
    testId,
    child: TextField(
      controller: controller,
      autofocus: autofocus,
      enabled: enabled,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      minLines: multiline ? 3 : 1,
      maxLines: multiline ? null : 1,
      keyboardType:
          keyboardType ??
          (numeric
              ? TextInputType.number
              : multiline
              ? TextInputType.multiline
              : TextInputType.text),
      inputFormatters: [
        if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
        if (numeric) FilteringTextInputFormatter.digitsOnly,
      ],
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: prefixIcon == null ? null : Icon(prefixIcon),
        errorText: errorText,
        helperText: helperText,
      ),
    ),
  );
}

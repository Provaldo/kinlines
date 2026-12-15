import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:material_ui/material_ui.dart';

/// `AppTextField`'s password variant (F-013): hidden text with a show / hide
/// button, no autocorrect or suggestions. Test id pattern: `field-<name>`;
/// the button is `<testId>-toggle`.
class AppPasswordField extends StatefulWidget {
  const new({
    required this.testId,
    required this.label,
    required this.showLabel,
    required this.hideLabel,
    this.controller,
    this.errorText,
    this.helperText,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.textInputAction,
    super.key,
  });

  final String testId;
  final String label;

  /// Screen-reader labels of the toggle ("Show password" / "Hide password").
  final String showLabel;
  final String hideLabel;
  final TextEditingController? controller;
  final String? errorText;
  final String? helperText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final TextInputAction? textInputAction;

  @override
  State<AppPasswordField> createState() => _AppPasswordFieldState();
}

class _AppPasswordFieldState extends State<AppPasswordField> {
  var _visible = false;

  @override
  Widget build(BuildContext context) => TestId(
    widget.testId,
    child: TextField(
      controller: widget.controller,
      autofocus: widget.autofocus,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      textInputAction: widget.textInputAction,
      obscureText: !_visible,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: TextInputType.visiblePassword,
      decoration: InputDecoration(
        labelText: widget.label,
        errorText: widget.errorText,
        helperText: widget.helperText,
        helperMaxLines: 3,
        errorMaxLines: 3,
        suffixIcon: TestId(
          '${widget.testId}-toggle',
          child: IconButton(
            tooltip: _visible ? widget.hideLabel : widget.showLabel,
            icon: Icon(
              _visible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              semanticLabel: _visible ? widget.hideLabel : widget.showLabel,
            ),
            onPressed: () => setState(() => _visible = !_visible),
          ),
        ),
      ),
    ),
  );
}

import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/features/circles/domain/circle.dart';
import 'package:circles/features/circles/domain/circle_rules.dart';
import 'package:circles/features/circles/presentation/circle_presentation.dart';
import 'package:material_ui/material_ui.dart';

/// Result of the editor. `name == null` means "keep following the localized
/// default name" (an untouched default circle, BR-CIRCLE-07).
typedef CircleEditorResult = ({String? name, CircleColor color});

/// Bottom sheet to create a circle or edit its name and color (F-002).
class CircleEditorSheet extends StatefulWidget {
  const new({
    required this.existingNames,
    this.circle,
    this.focusColor = false,
    super.key,
  });

  /// id → display name of all active circles (for BR-CIRCLE-03).
  final Map<String, String> existingNames;

  /// The circle being edited; `null` to create one.
  final Circle? circle;

  /// Opened from "Change color": don't pop up the keyboard.
  final bool focusColor;

  static Future<CircleEditorResult?> show(
    BuildContext context, {
    required Map<String, String> existingNames,
    Circle? circle,
    bool focusColor = false,
  }) => showModalBottomSheet<CircleEditorResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Cover the bottom navigation too: a modal sheet blocks the whole app.
    useRootNavigator: true,
    builder: (_) => CircleEditorSheet(
      existingNames: existingNames,
      circle: circle,
      focusColor: focusColor,
    ),
  );

  @override
  State<CircleEditorSheet> createState() => _CircleEditorSheetState();
}

class _CircleEditorSheetState extends State<CircleEditorSheet> {
  late final TextEditingController _name;
  late CircleColor _color;
  var _dirty = false;
  var _initialized = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _color = widget.circle?.color ?? _firstUnusedColor();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized && widget.circle != null) {
      _name.text = context.circleName(widget.circle!);
    }
    _initialized = true;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// New circles get a color not used yet when possible (mint first, the
  /// color the defaults leave free).
  CircleColor _firstUnusedColor() => CircleColor.mint;

  CircleNameValidation get _validation => validateCircleName(
    _name.text,
    widget.existingNames,
    excludingId: widget.circle?.id,
  );

  String? _errorText(CircleNameValidation v) {
    if (!_dirty) return null;
    return switch (v) {
      CircleNameValid() => null,
      CircleNameInvalid(error: CircleNameError.empty) =>
        context.l10n.circles_errorEmpty,
      CircleNameInvalid(error: CircleNameError.duplicate) =>
        context.l10n.circles_errorDuplicate,
      CircleNameInvalid(error: CircleNameError.tooLong) =>
        context.l10n.circles_errorTooLong(maxCircleNameLength),
    };
  }

  /// Validates the field at tap time (not a value captured at build time).
  void _save() {
    final validName = switch (_validation) {
      CircleNameValid(:final name) => name,
      CircleNameInvalid() => null,
    };
    if (validName == null) return;
    final circle = widget.circle;
    // Keep an untouched default circle localized (BR-CIRCLE-07).
    final keepDefault =
        circle != null &&
        circle.name == null &&
        validName == context.defaultCircleName(circle.defaultKey!);
    Navigator.of(context)
        .pop((name: keepDefault ? null : validName, color: _color));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final validation = _validation;
    final validName = switch (validation) {
      CircleNameValid(:final name) => name,
      CircleNameInvalid() => null,
    };

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                widget.circle == null
                    ? l10n.circles_editorNewTitle
                    : l10n.circles_editorEditTitle,
                style: text.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              testId: 'field-circle-name',
              label: l10n.circles_editorName,
              controller: _name,
              autofocus: !widget.focusColor,
              maxLength: maxCircleNameLength + 1,
              textInputAction: TextInputAction.done,
              errorText: _errorText(validation),
              onChanged: (_) => setState(() => _dirty = true),
              onSubmitted: (_) {
                _save();
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(l10n.circles_editorColor, style: text.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final c in CircleColor.values)
                  _ColorSwatch(
                    color: c,
                    selected: c == _color,
                    onTap: () => setState(() => _color = c),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              testId: 'btn-save-circle',
              label: l10n.common_save,
              expand: true,
              onPressed: validName == null ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

/// One color choice. Named for screen readers (never color alone).
class _ColorSwatch extends StatelessWidget {
  const new({required this.color, required this.selected, required this.onTap});

  final CircleColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final accent = t.accents.of(accentOf(color));
    return TestId(
      'color-${color.name}',
      child: Semantics(
        label: context.colorName(color),
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: AppSizes.touchTarget,
            height: AppSizes.touchTarget,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.container,
              border: Border.all(
                color: selected ? t.colors.onSurface : accent.accent,
                width: selected
                    ? AppSizes.outlineSelected * 2
                    : AppSizes.outlineSelected,
              ),
            ),
            child: selected
                ? Icon(
                    Icons.check_rounded,
                    color: accent.onContainer,
                    size: AppSizes.iconMd,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

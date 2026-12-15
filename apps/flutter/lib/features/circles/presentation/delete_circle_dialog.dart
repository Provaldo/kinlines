import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/presentation/circle_presentation.dart';
import 'package:material_ui/material_ui.dart';

/// Asks where to move the people of a circle being deleted (BR-CIRCLE-02).
/// Pops with the target circle id, or `null` when cancelled.
class DeleteCircleDialog extends StatefulWidget {
  const new({
    required this.circle,
    required this.peopleCount,
    required this.targets,
    super.key,
  });

  final Circle circle;
  final int peopleCount;

  /// The other active circles, in user order. Never empty.
  final List<Circle> targets;

  static Future<String?> show(
    BuildContext context, {
    required Circle circle,
    required int peopleCount,
    required List<Circle> targets,
  }) => showDialog<String>(
    context: context,
    builder: (_) => DeleteCircleDialog(
      circle: circle,
      peopleCount: peopleCount,
      targets: targets,
    ),
  );

  @override
  State<DeleteCircleDialog> createState() => _DeleteCircleDialogState();
}

class _DeleteCircleDialogState extends State<DeleteCircleDialog> {
  late String _target = widget.targets.first.id;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.circles_deleteTitle(context.circleName(widget.circle))),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.circles_deleteMoveBody(widget.peopleCount)),
          const SizedBox(height: AppSpacing.sm),
          RadioGroup<String>(
            groupValue: _target,
            onChanged: (v) => setState(() => _target = v ?? _target),
            child: Column(
              children: [
                for (final c in widget.targets)
                  TestId(
                    'move-target-${c.id}',
                    child: RadioListTile<String>(
                      value: c.id,
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.circleName(c)),
                      secondary: _ColorDot(color: c.color),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        AppButton(
          testId: 'btn-cancel',
          label: l10n.common_cancel,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(context).pop(),
        ),
        AppButton(
          testId: 'btn-delete-circle',
          label: l10n.circles_deleteConfirm,
          variant: AppButtonVariant.destructive,
          onPressed: () => Navigator.of(context).pop(_target),
        ),
      ],
    );
  }
}

class _ColorDot extends StatelessWidget {
  const new({required this.color});

  final CircleColor color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: AppSizes.statusDot,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: context.tokens.accents.of(accentOf(color)).accent,
        ),
      ),
    ),
  );
}

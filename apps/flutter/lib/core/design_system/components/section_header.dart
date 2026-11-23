import 'package:circles/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Header above a group of items, with an optional trailing action
/// (usually an `AppButton` with the text variant).
class SectionHeader extends StatelessWidget {
  const new(this.title, {this.action, super.key});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Semantics(header: true, child: Text(title, style: style)),
          ),
          ?action,
        ],
      ),
    );
  }
}

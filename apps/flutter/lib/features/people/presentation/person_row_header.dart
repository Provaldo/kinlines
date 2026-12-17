import 'package:kinlines/core/design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// The top of a person card on Reach out and Upcoming (F-021: the same thing
/// looks the same on both tabs): avatar in the circle colour, name, a
/// subtitle line and an optional [trailing] (the ⋮ menu).
class PersonRowHeader extends StatelessWidget {
  const new({
    required this.avatarTestId,
    required this.name,
    required this.subtitle,
    this.subtitleSpoken,
    this.hue,
    this.trailing,
    super.key,
  });

  final String avatarTestId;
  final String name;
  final String subtitle;

  /// [subtitle] with dates in full, for screen readers (ISSUE-016).
  final String? subtitleSpoken;
  final AccentHue? hue;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        PersonAvatar(testId: avatarTestId, name: name, hue: hue),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: text.titleMedium),
              SpokenText(
                subtitle,
                spoken: subtitleSpoken,
                style: text.bodySmall,
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// One reason line under [PersonRowHeader]: an icon (or a badge) and text.
class PersonReasonLine extends StatelessWidget {
  const new({required this.label, this.icon, this.badge, super.key});

  final String label;
  final IconData? icon;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          if (badge != null) ...[
            badge!,
            // Empty: the badge says it all (e.g. "Due today").
            if (label.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.sm),
              Flexible(child: Text(label, style: text.bodySmall)),
            ],
          ] else ...[
            Icon(icon, size: AppSizes.iconSm),
            const SizedBox(width: AppSpacing.sm),
            Flexible(child: Text(label, style: text.bodyMedium)),
          ],
        ],
      ),
    );
  }
}

import 'package:kinlines/core/design_system/components/person_avatar.dart';
import 'package:kinlines/core/design_system/components/status_badge.dart';
import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A person row in lists. Test id: `person-<personId>`.
class PersonTile extends StatelessWidget {
  const new({
    required this.testId,
    required this.name,
    required this.onTap,
    this.subtitle,
    this.hue,
    this.isFavorite = false,
    this.favoriteLabel,
    this.status,
    this.onLongPress,
    this.longPressHint,
    super.key,
  });

  final String testId;
  final String name;

  /// Usually the circle name.
  final String? subtitle;

  /// Circle accent for the avatar ring.
  final AccentHue? hue;
  final bool isFavorite;

  /// Localized word read by screen readers for the star ("Favorite").
  final String? favoriteLabel;

  /// Contact status badge under the subtitle (F-008), e.g. Overdue.
  final StatusBadgeKind? status;
  final VoidCallback onTap;

  /// E.g. the quick actions sheet (F-011).
  final VoidCallback? onLongPress;

  /// What long-press does, read by screen readers ("quick actions").
  final String? longPressHint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TestId(
      testId,
      child: Semantics(
        button: true,
        // The InkWell's own semantics are excluded below, so the actions are
        // given here (TalkBack double-tap / long-press).
        onTap: onTap,
        onLongPress: onLongPress,
        onLongPressHint: longPressHint,
        label: [
          name,
          ?subtitle,
          ?status?.label(context),
          if (isFavorite) ?favoriteLabel,
        ].join(', '),
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.touchTarget + AppSpacing.lg,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  PersonAvatar(testId: '$testId-avatar', name: name, hue: hue),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          name,
                          style: theme.textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: theme.textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (status != null)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.xxs),
                            child: StatusBadge(status!),
                          ),
                      ],
                    ),
                  ),
                  if (isFavorite)
                    Icon(
                      Icons.star_rounded,
                      size: AppSizes.iconMd,
                      color: theme.colorScheme.primary,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

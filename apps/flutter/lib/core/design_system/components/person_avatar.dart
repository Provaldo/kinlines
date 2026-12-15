import 'package:kinlines/core/design_system/components/status_badge.dart';
import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/theme/app_theme_tokens.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

enum PersonAvatarSize {
  small(AppSizes.avatarSm),
  medium(AppSizes.avatarMd),
  large(AppSizes.avatarLg);

  new(this.dimension);

  final double dimension;
}

/// Up to two initials: first letter of the first and last word.
/// Works per grapheme, so emoji and accented letters stay intact.
String initialsOf(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return '';
  final first = words.first.characters.first;
  final last = words.length > 1 ? words.last.characters.first : '';
  return (first + last).toUpperCase();
}

/// Photo or initials, with an optional circle-color ring and status dot.
/// Test id: `avatar-<personId>`.
///
/// The status dot is a glanceable extra; always pair it with a
/// [StatusBadge] or text nearby (never color alone, ADR-0013). Screen
/// readers get the status in the label.
class PersonAvatar extends StatelessWidget {
  const new({
    required this.testId,
    required this.name,
    this.photo,
    this.hue,
    this.status,
    this.size = PersonAvatarSize.medium,
    super.key,
  });

  final String testId;
  final String name;
  final ImageProvider? photo;

  /// Circle accent for the ring and initials background.
  final AccentHue? hue;
  final StatusBadgeKind? status;
  final PersonAvatarSize size;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final accent = hue == null ? null : t.accents.of(hue!);
    final fill = accent?.container ?? t.colors.primaryContainer;
    final onFill = accent?.onContainer ?? t.colors.onPrimaryContainer;
    final d = size.dimension;
    const ring = AppSizes.outlineSelected;
    final textStyle = switch (size) {
      PersonAvatarSize.small => AppTypography.labelMedium,
      PersonAvatarSize.medium => AppTypography.titleMedium,
      PersonAvatarSize.large => AppTypography.headlineSmall,
    };

    final face = ClipOval(
      child: ColoredBox(
        color: fill,
        child: photo != null
            ? Image(image: photo!, fit: BoxFit.cover, width: d, height: d)
            : Center(
                child: Text(
                  initialsOf(name),
                  style: textStyle.copyWith(color: onFill),
                  textScaler: TextScaler.noScaling,
                ),
              ),
      ),
    );

    final label = status == null
        ? name
        : context.l10n.avatar_semantics(name, status!.label(context));

    return TestId(
      testId,
      child: Semantics(
        label: label,
        image: true,
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: d,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: accent == null
                        ? null
                        : Border.all(color: accent.accent, width: ring),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(
                      accent == null
                          ? 0
                          : size == PersonAvatarSize.small
                          ? ring
                          : ring * 2,
                    ),
                    child: face,
                  ),
                ),
              ),
              if (status != null)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: AppSizes.statusDot,
                    height: AppSizes.statusDot,
                    decoration: BoxDecoration(
                      color: status!.color(context),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: t.colors.background,
                        width: ring,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

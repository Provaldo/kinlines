import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:material_ui/material_ui.dart';

/// Maps the domain color to the design-system accent (same names).
AccentHue accentOf(CircleColor color) => AccentHue.values.byName(color.name);

extension CircleL10nX on BuildContext {
  /// BR-CIRCLE-07: the user's name, or the localized default name.
  String circleName(Circle circle) => circle.displayName(defaultCircleName);

  String defaultCircleName(DefaultCircle d) => switch (d) {
    DefaultCircle.closeFriends => l10n.circle_default_close_friends,
    DefaultCircle.friends => l10n.circle_default_friends,
    DefaultCircle.family => l10n.circle_default_family,
    DefaultCircle.romantic => l10n.circle_default_romantic,
    DefaultCircle.flirts => l10n.circle_default_flirts,
    DefaultCircle.business => l10n.circle_default_business,
    DefaultCircle.acquaintances => l10n.circle_default_acquaintances,
  };

  String colorName(CircleColor color) => switch (color) {
    CircleColor.rose => l10n.color_rose,
    CircleColor.orange => l10n.color_orange,
    CircleColor.amber => l10n.color_amber,
    CircleColor.mint => l10n.color_mint,
    CircleColor.teal => l10n.color_teal,
    CircleColor.sky => l10n.color_sky,
    CircleColor.violet => l10n.color_violet,
    CircleColor.magenta => l10n.color_magenta,
  };

  /// id → display name, for BR-CIRCLE-03 uniqueness checks.
  Map<String, String> circleDisplayNames(Iterable<Circle> circles) => {
    for (final c in circles) c.id: circleName(c),
  };
}

import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/presentation/circle_presentation.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:material_ui/material_ui.dart';

/// The People filter chips with their counts (BR-PERSON-08): All, Favorites,
/// each circle that's on, Archived. Also above the person picker (F-021
/// change 3), there without Archived and with [idPrefix] on the test ids.
class PeopleFilterRow extends StatelessWidget {
  const new({
    required this.filter,
    required this.circles,
    required this.counts,
    required this.onChanged,
    this.showArchived = true,
    this.idPrefix = '',
    super.key,
  });

  /// Archived people can't be picked: the picker leaves the chip out.
  final bool showArchived;

  /// Before every chip's test id, e.g. `picker-` → `picker-filter-all`.
  final String idPrefix;

  final PeopleFilter filter;
  final List<Circle> circles;

  /// BR-PERSON-08: "Friends (20)".
  final Map<PeopleFilter, int> counts;
  final ValueChanged<PeopleFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String counted(String label, PeopleFilter f) =>
        l10n.people_filterWithCount(label, counts[f] ?? 0);
    // Paused said in words, not colour alone (F-020, ADR-0013).
    String circleLabel(Circle c) {
      final label = counted(context.circleName(c), PeopleFilter.circle(c.id));
      return c.isPaused ? l10n.circles_pausedChip(label) : label;
    }

    final favorites = AppFilterChip(
      testId: '${idPrefix}filter-favorites',
      label: counted(l10n.people_filterFavorites, const FavoritePeople()),
      icon: Icons.star_rounded,
      selected: filter is FavoritePeople,
      onTap: () => onChanged(const FavoritePeople()),
    );
    // BR-PERSON-08: no favorites yet → the chip waits at the end, before
    // Archived, so the circles come first.
    final favoritesFirst = (counts[const FavoritePeople()] ?? 0) > 0;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          AppFilterChip(
            testId: '${idPrefix}filter-all',
            label: counted(l10n.people_filterAll, const AllPeople()),
            selected: filter is AllPeople,
            onTap: () => onChanged(const AllPeople()),
          ),
          if (favoritesFirst) favorites,
          for (final c in circles)
            CircleChip(
              testId: '${idPrefix}circle-filter-${c.id}',
              label: circleLabel(c),
              hue: accentOf(c.color),
              selected: filter == PeopleFilter.circle(c.id),
              onTap: () => onChanged(PeopleFilter.circle(c.id)),
            ),
          if (!favoritesFirst) favorites,
          if (showArchived)
            AppFilterChip(
              testId: '${idPrefix}filter-archived',
              label: counted(
                l10n.people_filterArchived,
                const ArchivedPeople(),
              ),
              icon: Icons.inventory_2_outlined,
              selected: filter is ArchivedPeople,
              onTap: () => onChanged(const ArchivedPeople()),
            ),
        ],
      ),
    );
  }
}

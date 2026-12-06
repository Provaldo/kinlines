import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/router/route_names.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/circles/domain/circle.dart';
import 'package:circles/features/circles/presentation/circle_presentation.dart';
import 'package:circles/features/circles/presentation/circles_controller.dart';
import 'package:circles/features/goals/domain/goal_rules.dart';
import 'package:circles/features/goals/presentation/goals_controller.dart';
import 'package:circles/features/interactions/domain/interaction_rules.dart';
import 'package:circles/features/interactions/presentation/interaction_presentation.dart';
import 'package:circles/features/interactions/presentation/interactions_controller.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:circles/features/people/domain/person_rules.dart';
import 'package:circles/features/people/presentation/people_controller.dart';
import 'package:circles/features/quick_actions/presentation/quick_actions_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// People tab (F-001): search, filters, A–Z list with favorites on top.
/// Test id: `screen-people`.
class PeopleScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends ConsumerState<PeopleScreen> {
  final _searchController = TextEditingController();
  PeopleFilter _filter = const AllPeople();
  var _search = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// The + menu: Add person / Import from contacts (F-010) / Add follow-up /
  /// Log interaction. Scrolls at large text sizes.
  Future<void> _openAddMenu() async {
    final l10n = context.l10n;
    final choice = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TestId(
                'menu-add-person',
                child: ListTile(
                  leading: const Icon(Icons.person_add_alt_1_rounded),
                  title: Text(l10n.people_add),
                  onTap: () => Navigator.of(sheet).pop('add'),
                ),
              ),
              TestId(
                'menu-import-contacts',
                child: ListTile(
                  leading: const Icon(Icons.contacts_outlined),
                  title: Text(l10n.import_menu),
                  onTap: () => Navigator.of(sheet).pop('import'),
                ),
              ),
              TestId(
                'menu-scan-card',
                child: ListTile(
                  leading: const Icon(Icons.qr_code_scanner_rounded),
                  title: Text(l10n.scan_menu),
                  onTap: () => Navigator.of(sheet).pop('scan'),
                ),
              ),
              TestId(
                'menu-share-my-card',
                child: ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: Text(l10n.cards_shareMyCard),
                  onTap: () => Navigator.of(sheet).pop('my-card'),
                ),
              ),
              TestId(
                'menu-add-follow-up',
                child: ListTile(
                  leading: const Icon(Icons.add_alarm_rounded),
                  title: Text(l10n.followUps_add),
                  onTap: () => Navigator.of(sheet).pop('follow-up'),
                ),
              ),
              TestId(
                'menu-log-interaction',
                child: ListTile(
                  leading: const Icon(Icons.add_comment_outlined),
                  title: Text(l10n.interactions_log),
                  onTap: () => Navigator.of(sheet).pop('log'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'add':
        _addPerson();
      case 'import':
        await _importContacts();
      case 'my-card':
        await context.pushNamed(RouteNames.myCard);
      case 'scan':
        await context.pushNamed(RouteNames.scanCard);
      case 'log':
        await context.pushNamed(RouteNames.personLog);
      case 'follow-up':
        await context.pushNamed(
          RouteNames.personLog,
          queryParameters: {'for': 'follow-up'},
        );
    }
  }

  /// F-010 AC3: import several contacts, then say how many were added.
  Future<void> _importContacts() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final count = await context.pushNamed<int>(
      RouteNames.importContacts,
      queryParameters: {
        if (_filter case PeopleInCircle(:final circleId)) 'circleId': circleId,
      },
    );
    if (count == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(appSnackBar(message: l10n.import_added(count)));
  }

  void _addPerson() => context.pushNamed(
    RouteNames.personNew,
    queryParameters: {
      if (_filter case PeopleInCircle(:final circleId)) 'circleId': circleId,
    },
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final loaded = ref.watch(circlesProvider).value;
    final circles = [for (final c in loaded ?? <CircleWithCount>[]) c.circle];
    // The selected circle was turned off (or deleted) meanwhile: back to All
    // (BR-CIRCLE-08). It no longer has a chip, so it can't stay selected.
    if (_filter case PeopleInCircle(:final circleId)
        when loaded != null && !circles.any((c) => c.id == circleId)) {
      _filter = const AllPeople();
    }
    final people = ref.watch(peopleProvider(filter: _filter, search: _search));
    final sort = ref.watch(peopleSortSettingProvider);
    final last = ref.watch(lastContactedMapProvider).value ?? const {};
    final today = ref.watch(todayProvider);

    return TestId(
      'screen-people',
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.people_title),
          actions: [
            TestId(
              'btn-sort',
              child: PopupMenuButton<PeopleSort>(
                tooltip: l10n.people_sort,
                icon: Icon(Icons.sort_rounded, semanticLabel: l10n.people_sort),
                onSelected: ref.read(peopleSortSettingProvider.notifier).set,
                itemBuilder: (_) => [
                  CheckedPopupMenuItem(
                    value: PeopleSort.az,
                    checked: sort == PeopleSort.az,
                    child: Text(l10n.people_sortAz),
                  ),
                  CheckedPopupMenuItem(
                    value: PeopleSort.longestSinceContact,
                    checked: sort == PeopleSort.longestSinceContact,
                    child: Text(l10n.people_sortLongest),
                  ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: TestId(
          'btn-add-person',
          child: FloatingActionButton(
            tooltip: l10n.people_addMenuTitle,
            onPressed: _openAddMenu,
            child: Icon(
              Icons.add_rounded,
              semanticLabel: l10n.people_addMenuTitle,
            ),
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                0,
              ),
              child: AppTextField(
                testId: 'field-people-search',
                label: l10n.people_search,
                prefixIcon: Icons.search_rounded,
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: (v) => setState(() => _search = v),
              ),
            ),
            _FilterRow(
              filter: _filter,
              circles: circles,
              counts: ref.watch(peopleFilterCountsProvider),
              onChanged: (f) => setState(() => _filter = f),
            ),
            Expanded(
              child: switch (people) {
                AsyncData(:final value) => _PeopleList(
                  // BR-INT-05: favorites stay on top in both sorts.
                  people: sort == PeopleSort.longestSinceContact
                      ? sortByLongestSinceContact(value, last)
                      : value,
                  lastContacted: last,
                  statuses: ref.watch(goalStatusesProvider).value ?? const {},
                  today: today,
                  circles: {for (final c in circles) c.id: c},
                  showSections: _filter is AllPeople,
                  empty: _emptyState(context, circles),
                ),
                AsyncError() => Center(child: Text(l10n.common_error)),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, List<Circle> circles) {
    final l10n = context.l10n;
    if (_search.trim().isNotEmpty) {
      return EmptyState(
        testId: 'empty-search',
        icon: Icons.search_off_rounded,
        title: l10n.people_noResults(_search.trim()),
      );
    }
    return switch (_filter) {
      AllPeople() => EmptyState(
        testId: 'empty-people',
        icon: Icons.diversity_1_rounded,
        title: l10n.people_emptyTitle,
        message: l10n.people_emptyMessage,
        action: AppButton(
          testId: 'btn-empty-add-person',
          label: l10n.people_add,
          icon: Icons.add_rounded,
          onPressed: _addPerson,
        ),
      ),
      FavoritePeople() => EmptyState(
        testId: 'empty-favorites',
        icon: Icons.star_outline_rounded,
        title: l10n.people_emptyFavorites,
        message: l10n.people_emptyFavoritesMessage,
      ),
      ArchivedPeople() => EmptyState(
        testId: 'empty-archived',
        icon: Icons.inventory_2_outlined,
        title: l10n.people_emptyArchived,
      ),
      PeopleInCircle(:final circleId) => EmptyState(
        testId: 'empty-circle',
        icon: Icons.bubble_chart_outlined,
        title: switch (circles.where((c) => c.id == circleId).firstOrNull) {
          final c? => l10n.people_emptyCircle(context.circleName(c)),
          null => l10n.people_emptyTitle,
        },
      ),
    };
  }
}

class _FilterRow extends StatelessWidget {
  const new({
    required this.filter,
    required this.circles,
    required this.counts,
    required this.onChanged,
  });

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
      testId: 'filter-favorites',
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
            testId: 'filter-all',
            label: counted(l10n.people_filterAll, const AllPeople()),
            selected: filter is AllPeople,
            onTap: () => onChanged(const AllPeople()),
          ),
          if (favoritesFirst) favorites,
          for (final c in circles)
            CircleChip(
              testId: 'circle-filter-${c.id}',
              label: circleLabel(c),
              hue: accentOf(c.color),
              selected: filter == PeopleFilter.circle(c.id),
              onTap: () => onChanged(PeopleFilter.circle(c.id)),
            ),
          if (!favoritesFirst) favorites,
          AppFilterChip(
            testId: 'filter-archived',
            label: counted(l10n.people_filterArchived, const ArchivedPeople()),
            icon: Icons.inventory_2_outlined,
            selected: filter is ArchivedPeople,
            onTap: () => onChanged(const ArchivedPeople()),
          ),
        ],
      ),
    );
  }
}

/// Flat list with optional "Favorites" / "Everyone" headers (BR-PERSON-07).
class _PeopleList extends StatelessWidget {
  const new({
    required this.people,
    required this.circles,
    required this.showSections,
    required this.empty,
    required this.lastContacted,
    required this.statuses,
    required this.today,
  });

  final List<Person> people;
  final Map<String, DateTime> lastContacted;
  final Map<String, PersonGoalStatus> statuses;
  final DateTime today;
  final Map<String, Circle> circles;
  final bool showSections;
  final Widget empty;

  @override
  Widget build(BuildContext context) {
    if (people.isEmpty) return empty;
    final l10n = context.l10n;
    final favorites = people.where((p) => p.isFavorite).length;
    final sections = showSections && favorites > 0;
    final items = <Object>[
      if (sections) l10n.people_sectionFavorites,
      ...people.take(favorites),
      if (sections && favorites < people.length) l10n.people_sectionEveryone,
      ...people.skip(favorites),
    ];

    return ListView.builder(
      padding: const EdgeInsets.only(
        top: AppSpacing.sm,
        bottom: AppSizes.touchTarget * 2,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) => switch (items[i]) {
        final String header => Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: SectionHeader(header),
        ),
        final Person p => _PersonRow(
          person: p,
          circle: circles[p.circleId],
          lastContacted: lastContacted[p.id],
          status: statuses[p.id]?.status,
          today: today,
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _PersonRow extends StatelessWidget {
  const new({
    required this.person,
    required this.circle,
    required this.lastContacted,
    required this.status,
    required this.today,
  });

  final Person person;
  final Circle? circle;
  final DateTime? lastContacted;

  /// Only Overdue / Due today show a badge in the list (F-008).
  final ContactStatus? status;
  final DateTime today;

  @override
  Widget build(BuildContext context) => PersonTile(
    testId: 'person-${person.id}',
    name: displayLabel(person),
    // "Friends · 3 weeks ago" (F-005 AC8).
    subtitle: [
      if (circle != null) context.circleName(circle!),
      if (lastContacted == null)
        context.l10n.notContacted
      else
        context.rowSinceText(lastContacted!, today),
    ].join(' · '),
    hue: circle == null ? null : accentOf(circle!.color),
    isFavorite: person.isFavorite,
    favoriteLabel: context.l10n.person_favorite,
    status: switch (status) {
      Overdue() => StatusBadgeKind.overdue,
      DueToday() => StatusBadgeKind.due,
      _ => null,
    },
    onTap: () => context.pushNamed(
      RouteNames.person,
      pathParameters: {'personId': person.id},
    ),
    // F-011 AC4: long-press → call / message.
    onLongPress: () => showQuickActionsSheet(context, person),
    longPressHint: context.l10n.qa_longPressHint,
  );
}

/// The parts of the onboarding tour (F-014 change 1, tour v2).
enum TourPart {
  /// Part A: what the app is for.
  welcome('welcome'),

  /// Part B: the 4 tabs and what each is for.
  map('map'),

  /// Part C: each page's key parts, the first time it opens.
  reachOut('reach_out'),
  people('people'),
  person('person'),
  upcoming('upcoming'),
  settings('settings');

  new(this.key);

  /// Stored in `tour_seen`.
  final String key;

  static TourPart? fromKey(String key) =>
      values.where((p) => p.key == key).firstOrNull;
}

/// Parts A + B: they run together at app start (AC8).
const List<TourPart> introParts = [TourPart.welcome, TourPart.map];

/// Settings → Take the tour → Whole tour.
const List<TourPart> wholeTour = TourPart.values;

/// The page's own part (C) for a path of the app, or null (BR-TOUR-01).
/// Paths: `/reach-out`, `/people`, `/people/<id>`, `/upcoming`, `/settings`;
/// pages under them (forms, sheets, sub-pages) have no part.
TourPart? tourPartForPath(String path) {
  final segments = path.split('/').where((s) => s.isNotEmpty).toList();
  return switch (segments) {
    ['reach-out'] => TourPart.reachOut,
    ['people'] => TourPart.people,
    ['people', final id] when !_peopleSubPages.contains(id) => TourPart.person,
    ['upcoming'] => TourPart.upcoming,
    ['settings'] => TourPart.settings,
    _ => null,
  };
}

/// `/people/<x>` pages that aren't a person.
const _peopleSubPages = {'new', 'import', 'my-card', 'scan', 'received'};

/// BR-TOUR-01: the part to start when [path] opens: its page's part, once
/// the intro was seen and that part wasn't.
TourPart? tourPartToStart({required Set<TourPart> seen, required String path}) {
  if (!seen.containsAll(introParts)) return null;
  final part = tourPartForPath(path);
  return part == null || seen.contains(part) ? null : part;
}

/// `tour_seen` → parts. A finished v1 tour (`tour_completed = true`) counts
/// as all seen (AC11).
Set<TourPart> parseSeenParts(String? stored, {required bool legacyCompleted}) {
  if (legacyCompleted) return TourPart.values.toSet();
  if (stored == null || stored.isEmpty) return {};
  return {for (final k in stored.split(',')) ?TourPart.fromKey(k.trim())};
}

/// Parts → `tour_seen`, in a stable order.
String formatSeenParts(Set<TourPart> parts) => [
  for (final p in TourPart.values)
    if (parts.contains(p)) p.key,
].join(',');

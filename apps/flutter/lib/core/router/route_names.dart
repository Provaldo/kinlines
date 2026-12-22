/// Route names and paths. Navigate by name: `context.goNamed(RouteNames.x)`.
abstract final class RouteNames {
  static const reachOut = 'reach-out';
  static const weeklyPlan = 'weekly-plan';
  static const upcomingAdd = 'upcoming-add';
  static const people = 'people';
  static const personNew = 'person-new';
  static const person = 'person';
  static const personEdit = 'person-edit';
  static const personLog = 'person-log';
  static const personTimeline = 'person-timeline';
  static const importContacts = 'import-contacts';
  static const myCard = 'my-card';
  static const personShare = 'person-share';
  static const scanCard = 'scan-card';
  static const receivedCard = 'received-card';
  static const myCards = 'my-cards';
  static const cardNew = 'card-new';
  static const card = 'card';
  static const cardEdit = 'card-edit';
  static const upcoming = 'upcoming';
  static const settings = 'settings';
  static const circles = 'circles';
  static const reminderSettings = 'reminder-settings';
  static const contactGoals = 'contact-goals';
  static const phoneRegion = 'phone-region';
  static const security = 'security';
  static const backup = 'backup';
  static const usage = 'usage';
  static const crashes = 'crashes';
  static const language = 'language';
  static const appearance = 'appearance';
}

abstract final class RoutePaths {
  /// Home (F-009).
  static const reachOut = '/reach-out';

  /// Relative to [upcoming] (F-016; moved by F-021).
  static const weeklyPlan = 'plan';
  static const upcomingAdd = 'add';
  static const people = '/people';

  /// Relative to [people].
  static const personNew = 'new';
  static const person = ':personId';
  static const personEdit = 'edit';
  static const personLog = 'log';
  static const personTimeline = 'timeline';

  /// Relative to [people] (F-010). `?pick=1` picks one contact for the form.
  static const importContacts = 'import';

  /// Relative to [people] (F-015): the default card, from People "+".
  static const myCard = 'my-card';

  /// Relative to [people] (F-015).
  static const scanCard = 'scan';

  /// Relative to [people] (F-015); `extra` is the list of received cards.
  static const receivedCard = 'received';

  /// Relative to [person] (F-015).
  static const personShare = 'share';

  /// Relative to [settings] (F-015).
  static const myCards = 'cards';
  static const cardNew = 'new';
  static const card = ':cardId';
  static const cardEdit = 'edit';
  static const upcoming = '/upcoming';
  static const settings = '/settings';

  /// Relative to [settings].
  static const circles = 'circles';
  static const reminderSettings = 'reminders';
  static const contactGoals = 'goals';
  static const phoneRegion = 'phone-region';
  static const security = 'security';
  static const backup = 'backup';
  static const usage = 'usage';
  static const crashes = 'crashes';
  static const language = 'language';
  static const appearance = 'appearance';
}

/// A day as a `YYYY-MM-DD` query parameter (e.g. `?day=` for
/// [RouteNames.upcomingAdd]).
String dayParam(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The day in a [dayParam] value (a UTC midnight), or null.
DateTime? parseDayParam(String? s) {
  final p = s?.split('-').map(int.tryParse).toList();
  if (p == null || p.length != 3 || p.contains(null)) return null;
  return DateTime.utc(p[0]!, p[1]!, p[2]!);
}

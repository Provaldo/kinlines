/// Route names and paths. Navigate by name: `context.goNamed(RouteNames.x)`.
abstract final class RouteNames {
  static const reachOut = 'reach-out';
  static const people = 'people';
  static const personNew = 'person-new';
  static const person = 'person';
  static const personEdit = 'person-edit';
  static const personLog = 'person-log';
  static const personTimeline = 'person-timeline';
  static const importContacts = 'import-contacts';
  static const upcoming = 'upcoming';
  static const settings = 'settings';
  static const circles = 'circles';
  static const reminderSettings = 'reminder-settings';
  static const contactGoals = 'contact-goals';
  static const phoneRegion = 'phone-region';
}

abstract final class RoutePaths {
  /// Home (F-009).
  static const reachOut = '/reach-out';
  static const people = '/people';

  /// Relative to [people].
  static const personNew = 'new';
  static const person = ':personId';
  static const personEdit = 'edit';
  static const personLog = 'log';
  static const personTimeline = 'timeline';

  /// Relative to [people] (F-010). `?pick=1` picks one contact for the form.
  static const importContacts = 'import';
  static const upcoming = '/upcoming';
  static const settings = '/settings';

  /// Relative to [settings].
  static const circles = 'circles';
  static const reminderSettings = 'reminders';
  static const contactGoals = 'goals';
  static const phoneRegion = 'phone-region';
}

import 'package:drift/drift.dart';

/// Columns every table has (data-model.md): UUID id, UTC timestamps and a
/// soft-delete marker (BR-DATA-01).
mixin BaseColumns on Table {
  TextColumn get id => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// `Circle` in data-model.md / schema.sql.
@DataClassName('CircleRow')
class Circles extends Table with BaseColumns {
  /// User-given name; null for an untouched default circle (BR-CIRCLE-07).
  TextColumn get name => text().nullable()();
  TextColumn get defaultKey => text().nullable()();

  /// Accent hue name (`rose`, `sky`, …).
  TextColumn get colorToken => text()();
  TextColumn get icon => text().nullable()();
  IntColumn get sortOrder => integer()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();

  /// JSON reminder rules (F-007, BR-REM-06); null = app defaults.
  TextColumn get reminderRules => text().nullable()();

  /// Turned off (F-020, BR-CIRCLE-08); null = on.
  DateTimeColumn get offAt => dateTime().nullable()();

  /// Paused (F-020, BR-CIRCLE-09); null = not paused.
  DateTimeColumn get pausedAt => dateTime().nullable()();
}

/// `Person` in data-model.md / schema.sql.
@DataClassName('PersonRow')
class People extends Table with BaseColumns {
  TextColumn get circleId => text().references(Circles, #id)();
  TextColumn get firstName => text()();
  TextColumn get lastName => text().nullable()();
  TextColumn get displayName => text().nullable()();
  TextColumn get photoPath => text().nullable()();
  TextColumn get notes => text().nullable()();

  /// Link to the phone contact it was imported from (F-010).
  TextColumn get phoneContactId => text().nullable()();

  /// Last import / "Update from phone" (F-010).
  DateTimeColumn get phoneContactSyncedAt => dateTime().nullable()();

  /// Where we met, free text (F-015, BR-CARD-04).
  TextColumn get metWhere => text().nullable()();

  /// When we met, local day `YYYY-MM-DD` (F-015).
  TextColumn get metOn => text().nullable()();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  DateTimeColumn get archivedAt => dateTime().nullable()();

  /// Normalized names for search and sorting (BR-PERSON-03/04).
  TextColumn get searchKey => text().withDefault(const Constant(''))();
}

/// `Fact` in data-model.md / schema.sql (F-003).
@DataClassName('FactRow')
class Facts extends Table with BaseColumns {
  TextColumn get personId => text().references(People, #id)();

  /// `FactType.key`.
  TextColumn get type => text()();
  TextColumn get title => text().nullable()();
  TextColumn get body => text()();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
  BoolColumn get sensitive => boolean().withDefault(const Constant(false))();
}

/// `PersonLink` in data-model.md / schema.sql (F-003). Exactly one of
/// [relatedPersonId] / [name] is set (BR-LINK-01).
@DataClassName('PersonLinkRow')
class PersonLinks extends Table with BaseColumns {
  TextColumn get personId => text().references(People, #id)();
  TextColumn get relatedPersonId => text().nullable().references(People, #id)();
  TextColumn get name => text().nullable()();

  /// `Relation.name`.
  TextColumn get relation => text()();
  TextColumn get notes => text().nullable()();
}

/// `ImportantDate` in data-model.md / schema.sql (F-004).
@DataClassName('ImportantDateRow')
class ImportantDates extends Table with BaseColumns {
  TextColumn get personId => text().references(People, #id)();

  /// `DateKind.key`.
  TextColumn get kind => text()();
  TextColumn get label => text().nullable()();

  /// `YYYY-MM-DD` or `--MM-DD` (BR-DATE-01).
  TextColumn get date => text()();

  /// `Recurrence.name`.
  TextColumn get recurrence => text().withDefault(const Constant('yearly'))();

  /// JSON list of `{n, unit}` reminders; `[]` = off; null = follow the
  /// circle rule (BR-REM-06/08). Was `reminder_offsets_days` (days) until v8.
  TextColumn get reminders => text().nullable()();
}

/// `Interaction` in data-model.md / schema.sql (F-005).
@DataClassName('InteractionRow')
@TableIndex(name: 'interactions_person_time', columns: {#personId, #occurredAt})
class Interactions extends Table with BaseColumns {
  TextColumn get personId => text().references(People, #id)();

  /// UTC.
  DateTimeColumn get occurredAt => dateTime()();

  /// `Medium.key`.
  TextColumn get medium => text()();

  /// `Initiator.name`: me | them | unknown.
  TextColumn get initiatedBy => text().withDefault(const Constant('unknown'))();
  TextColumn get notes => text().nullable()();
}

/// `FollowUp` in data-model.md / schema.sql (F-006).
@DataClassName('FollowUpRow')
class FollowUps extends Table with BaseColumns {
  TextColumn get personId => text().references(People, #id)();

  /// Local day `YYYY-MM-DD`.
  TextColumn get dueDate => text()();

  /// Private (BR-FU-05).
  TextColumn get topics => text().nullable()();

  /// open | done | dismissed.
  TextColumn get status => text().withDefault(const Constant('open'))();

  /// Null = circle rule (BR-REM-06).
  BoolColumn get notify => boolean().nullable()();
  TextColumn get completedByInteractionId =>
      text().nullable().references(Interactions, #id)();

  /// Local `HH:MM`; null = the daily reminder time (F-016, BR-PLAN-04).
  TextColumn get dueTime => text().nullable()();

  /// manual | weekly_plan (F-016).
  TextColumn get origin => text().withDefault(const Constant('manual'))();
}

/// `AppSetting` in data-model.md (F-007, ADR-0015): small key-value settings,
/// stored in the encrypted database.
@DataClassName('AppSettingRow')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// `CommunicationGoal` in data-model.md (F-008). One per circle and at most
/// one override per person. Rows are replaced or hard-deleted (settings-like).
@DataClassName('CommunicationGoalRow')
class CommunicationGoals extends Table with BaseColumns {
  /// circle | person.
  TextColumn get ownerType => text()();
  TextColumn get ownerId => text()();

  /// 1–10 (BR-GOAL-01).
  IntColumn get cadenceCount => integer()();

  /// week | month | quarter | year.
  TextColumn get cadencePeriod => text()();

  /// JSON list of `Medium.key`.
  TextColumn get preferredMedia => text().withDefault(const Constant('[]'))();

  /// Circle: Off when false. Person: "No goal" when false (BR-GOAL-02).
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {ownerType, ownerId},
  ];
}

/// `ContactMethod` in data-model.md / schema.sql (F-010).
@DataClassName('ContactMethodRow')
@TableIndex(name: 'contact_methods_person', columns: {#personId})
class ContactMethods extends Table with BaseColumns {
  TextColumn get personId => text().references(People, #id)();

  /// `ContactKind.key`.
  TextColumn get kind => text()();

  /// As entered (BR-CONTACT-04); empty for an app on the primary mobile.
  TextColumn get value => text()();

  /// `MethodLabel.key` (phone / email) or free text (other).
  TextColumn get label => text().nullable()();
  BoolColumn get isPrimary => boolean().withDefault(const Constant(false))();
}

/// `MyCard` in data-model.md / schema.sql (F-015): the user's own cards.
@DataClassName('MyCardRow')
class MyCards extends Table with BaseColumns {
  TextColumn get label => text()();
  TextColumn get firstName => text()();
  TextColumn get lastName => text().nullable()();
  TextColumn get title => text().nullable()();
  TextColumn get company => text().nullable()();
  TextColumn get note => text().nullable()();

  /// JSON list of `{kind, value, label?}` (ContactKind keys).
  TextColumn get methods => text().withDefault(const Constant('[]'))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer()();
}

/// Gift ideas for a person (F-022). Private (BR-GIFT-04).
@DataClassName('GiftIdeaRow')
@TableIndex(name: 'gift_ideas_person', columns: {#personId})
class GiftIdeas extends Table with BaseColumns {
  TextColumn get personId => text().references(People, #id)();

  /// Trimmed, 1–200 characters (BR-GIFT-01).
  TextColumn get body => text().named('text')();

  /// Local day `YYYY-MM-DD` it was given; NULL = still an idea.
  TextColumn get givenOn => text().nullable()();
}

/// `UsageCount` in data-model.md (F-017, ADR-0023): how many times a key from
/// the fixed list (BR-USAGE-01) happened on a local day. Device data: never
/// in a backup (BR-USAGE-05).
@DataClassName('UsageCountRow')
class UsageCounts extends Table {
  /// Local day `YYYY-MM-DD`.
  TextColumn get day => text()();
  TextColumn get key => text()();
  IntColumn get count => integer()();

  @override
  Set<Column<Object>> get primaryKey => {day, key};
}

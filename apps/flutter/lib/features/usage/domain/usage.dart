import 'package:freezed_annotation/freezed_annotation.dart';

part 'usage.freezed.dart';

/// How a [UsageKey] is shown on Your usage (F-017).
enum UsageGroup { app, tab, feature, setting }

/// BR-USAGE-01: the fixed list of things F-017 counts. Only these keys are
/// ever stored, so nothing free-form (and so no personal data) can be.
/// [key] is what the database stores; never rename one.
enum UsageKey {
  /// The app came to the foreground (BR-USAGE-02: the day counts as used).
  appOpened('app.open', UsageGroup.app),

  tabReachOut('tab.reach_out', UsageGroup.tab),
  tabPeople('tab.people', UsageGroup.tab),
  tabUpcoming('tab.upcoming', UsageGroup.tab),
  tabSettings('tab.settings', UsageGroup.tab),

  personAdded('person.add', UsageGroup.feature),
  personImported('person.import', UsageGroup.feature),
  personOpened('person.open', UsageGroup.feature),
  timelineOpened('timeline.open', UsageGroup.feature),
  interactionLogged('interaction.log', UsageGroup.feature),
  followUpAdded('follow_up.add', UsageGroup.feature),
  followUpDone('follow_up.done', UsageGroup.feature),
  dateAdded('date.add', UsageGroup.feature),
  factAdded('fact.add', UsageGroup.feature),
  importantPersonAdded('link.add', UsageGroup.feature),
  giftIdeaAdded('gift_idea.add', UsageGroup.feature),
  giftIdeaGiven('gift_idea.given', UsageGroup.feature),
  contactDetailsSaved('contact_methods.save', UsageGroup.feature),
  quickAction('quick_action', UsageGroup.feature),
  personGoalSet('person_goal.set', UsageGroup.feature),
  weeklyPlanOpened('weekly_plan.open', UsageGroup.feature),
  weeklyPlanSaved('weekly_plan.save', UsageGroup.feature),
  myCardOpened('my_card.open', UsageGroup.feature),
  cardReceived('card.receive', UsageGroup.feature),
  personShared('person.share', UsageGroup.feature),
  backupOpened('backup.open', UsageGroup.feature),
  tourReplayed('tour.replay', UsageGroup.feature),

  /// F-024: a tab reached by swiping (also counted as that tab's open).
  tabSwiped('tab.swipe', UsageGroup.feature),

  settingLanguage('setting.language', UsageGroup.setting),
  settingPhoneRegion('setting.phone_region', UsageGroup.setting),
  settingReminders('setting.reminders', UsageGroup.setting),
  settingWeeklyPlan('setting.weekly_plan', UsageGroup.setting),
  settingCircles('setting.circles', UsageGroup.setting),
  settingContactGoals('setting.contact_goals', UsageGroup.setting),
  settingUpcomingView('setting.upcoming_view', UsageGroup.setting),

  /// F-026: light / dark / system, and the colour theme.
  settingAppearance('setting.appearance', UsageGroup.setting),
  settingColorTheme('setting.color_theme', UsageGroup.setting);

  new(this.key, this.group);

  final String key;
  final UsageGroup group;

  /// The key stored as [stored], or null for one this version doesn't know
  /// (from a newer app); such rows are ignored.
  static UsageKey? fromKey(String stored) {
    for (final k in values) {
      if (k.key == stored) return k;
    }
    return null;
  }
}

/// How many times [key] happened on [day] (local day as UTC midnight).
@freezed
abstract class UsageCount with _$UsageCount {
  const factory({
    required DateTime day,
    required UsageKey key,
    required int count,
  }) = _UsageCount;
}

/// Everything Your usage shows (F-017).
@freezed
abstract class UsageState with _$UsageState {
  const factory({
    /// BR-USAGE-04: on unless the user turned it off.
    @Default(true) bool enabled,

    /// The local day counting started or was reset; null = nothing counted
    /// yet.
    DateTime? since,
    @Default(<UsageCount>[]) List<UsageCount> counts,

    /// BR-USAGE-06: "Don't ask again", or the user already shared.
    @Default(false) bool inviteNever,

    /// BR-USAGE-06: the day "Not now" was tapped.
    DateTime? inviteLater,
  }) = _UsageState;
}

/// The parts of the app the feedback form asks about (F-017).
enum FeedbackPart {
  reachOut,
  people,
  person,
  upcoming,
  weeklyPlan,
  giftIdeas,
  contactGoals,
  myCard,
}

/// One answer per part (F-017).
enum FeedbackRating { useful, notSure, notUseful, notTried }

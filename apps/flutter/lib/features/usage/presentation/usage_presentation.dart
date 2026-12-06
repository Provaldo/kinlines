import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/features/usage/domain/usage.dart';
import 'package:material_ui/material_ui.dart';

/// What Your usage calls each counted thing (F-017).
extension UsageLabels on BuildContext {
  String usageLabel(UsageKey key) {
    final l10n = this.l10n;
    return switch (key) {
      UsageKey.appOpened => l10n.usage_days,
      UsageKey.tabReachOut => l10n.nav_reachOut,
      UsageKey.tabPeople => l10n.nav_people,
      UsageKey.tabUpcoming => l10n.nav_upcoming,
      UsageKey.tabSettings => l10n.nav_settings,
      UsageKey.personAdded => l10n.usageKey_personAdded,
      UsageKey.personImported => l10n.usageKey_personImported,
      UsageKey.personOpened => l10n.usageKey_personOpened,
      UsageKey.timelineOpened => l10n.usageKey_timelineOpened,
      UsageKey.interactionLogged => l10n.usageKey_interactionLogged,
      UsageKey.followUpAdded => l10n.usageKey_followUpAdded,
      UsageKey.followUpDone => l10n.usageKey_followUpDone,
      UsageKey.dateAdded => l10n.usageKey_dateAdded,
      UsageKey.factAdded => l10n.usageKey_factAdded,
      UsageKey.importantPersonAdded => l10n.usageKey_importantPersonAdded,
      UsageKey.giftIdeaAdded => l10n.usageKey_giftIdeaAdded,
      UsageKey.giftIdeaGiven => l10n.usageKey_giftIdeaGiven,
      UsageKey.contactDetailsSaved => l10n.usageKey_contactDetailsSaved,
      UsageKey.quickAction => l10n.usageKey_quickAction,
      UsageKey.personGoalSet => l10n.usageKey_personGoalSet,
      UsageKey.weeklyPlanOpened => l10n.usageKey_weeklyPlanOpened,
      UsageKey.weeklyPlanSaved => l10n.usageKey_weeklyPlanSaved,
      UsageKey.myCardOpened => l10n.usageKey_myCardOpened,
      UsageKey.cardReceived => l10n.usageKey_cardReceived,
      UsageKey.personShared => l10n.usageKey_personShared,
      UsageKey.backupOpened => l10n.usageKey_backupOpened,
      UsageKey.tourReplayed => l10n.usageKey_tourReplayed,
      UsageKey.settingLanguage => l10n.settings_language,
      UsageKey.settingPhoneRegion => l10n.settings_phoneRegion,
      UsageKey.settingReminders => l10n.usageKey_settingReminders,
      UsageKey.settingWeeklyPlan => l10n.usageKey_settingWeeklyPlan,
      UsageKey.settingCircles => l10n.settings_circles,
      UsageKey.settingContactGoals => l10n.settings_goals,
      UsageKey.settingUpcomingView => l10n.usageKey_settingUpcomingView,
    };
  }
}

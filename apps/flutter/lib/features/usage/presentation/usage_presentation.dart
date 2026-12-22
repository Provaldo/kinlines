import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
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
      UsageKey.tabSwiped => l10n.usageKey_tabSwiped,
      UsageKey.settingLanguage => l10n.settings_language,
      UsageKey.settingPhoneRegion => l10n.settings_phoneRegion,
      UsageKey.settingReminders => l10n.usageKey_settingReminders,
      UsageKey.settingWeeklyPlan => l10n.usageKey_settingWeeklyPlan,
      UsageKey.settingCircles => l10n.settings_circles,
      UsageKey.settingContactGoals => l10n.settings_goals,
      UsageKey.settingUpcomingView => l10n.usageKey_settingUpcomingView,
      UsageKey.settingAppearance => l10n.settings_appearance,
      UsageKey.settingColorTheme => l10n.appearance_colorsTitle,
    };
  }

  /// A part of the app the feedback form asks about.
  String feedbackPartLabel(FeedbackPart part) {
    final l10n = this.l10n;
    return switch (part) {
      // F-017 change 4: say what kind of thing each part is.
      FeedbackPart.reachOut => l10n.feedbackPart_reachOut,
      FeedbackPart.people => l10n.feedbackPart_people,
      FeedbackPart.person => l10n.feedbackPart_person,
      FeedbackPart.upcoming => l10n.feedbackPart_upcoming,
      FeedbackPart.weeklyPlan => l10n.feedbackPart_weeklyPlan,
      FeedbackPart.giftIdeas => l10n.feedbackPart_giftIdeas,
      FeedbackPart.contactGoals => l10n.feedbackPart_contactGoals,
      FeedbackPart.myCard => l10n.feedbackPart_myCard,
    };
  }

  String feedbackRatingLabel(FeedbackRating rating) {
    final l10n = this.l10n;
    return switch (rating) {
      FeedbackRating.useful => l10n.feedbackRating_useful,
      FeedbackRating.notSure => l10n.feedbackRating_notSure,
      FeedbackRating.notUseful => l10n.feedbackRating_notUseful,
      FeedbackRating.notTried => l10n.feedbackRating_notTried,
    };
  }
}

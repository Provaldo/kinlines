import 'package:circles/features/usage/domain/usage.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'usage_rules.freezed.dart';

/// Week [number] (1 = the first 7 days from "since"): [daysUsed] of [days].
/// [days] is 7, or fewer for the week still going on.
@freezed
abstract class WeekUse with _$WeekUse {
  const factory({
    required int number,
    required int daysUsed,
    required int days,
  }) = _WeekUse;
}

/// BR-USAGE-02: days used per week from [since] to [today], newest first.
/// A day is used when the app was opened that day.
List<WeekUse> weeksUsed(
  List<UsageCount> counts, {
  required DateTime since,
  required DateTime today,
}) {
  final totalDays = today.difference(since).inDays + 1;
  if (totalDays <= 0) return const [];
  final used = {
    for (final c in counts)
      if (c.key == UsageKey.appOpened && c.count > 0) c.day,
  };
  final weeks = <WeekUse>[];
  for (var start = 0; start < totalDays; start += 7) {
    final days = (totalDays - start).clamp(1, 7);
    var daysUsed = 0;
    for (var d = 0; d < days; d++) {
      if (used.contains(since.add(Duration(days: start + d)))) daysUsed++;
    }
    weeks.add(WeekUse(number: start ~/ 7 + 1, daysUsed: daysUsed, days: days));
  }
  return weeks.reversed.toList();
}

/// Totals of [group]'s keys, most used first (ties in list order). Keys never
/// used are left out.
List<(UsageKey, int)> mostUsed(List<UsageCount> counts, UsageGroup group) {
  final totals = <UsageKey, int>{};
  for (final c in counts) {
    if (c.key.group == group) totals[c.key] = (totals[c.key] ?? 0) + c.count;
  }
  return [
    for (final k in UsageKey.values)
      if ((totals[k] ?? 0) > 0) (k, totals[k]!),
  ]..sort((a, b) {
    final byCount = b.$2.compareTo(a.$2);
    return byCount != 0 ? byCount : a.$1.index.compareTo(b.$1.index);
  });
}

/// Features with no count since counting started ("Not used yet").
List<UsageKey> neverUsed(List<UsageCount> counts) {
  final used = {
    for (final c in counts)
      if (c.count > 0) c.key,
  };
  return [
    for (final k in UsageKey.values)
      if (k.group == UsageGroup.feature && !used.contains(k)) k,
  ];
}

/// BR-USAGE-06: days of use before the invitation to share.
const usageInviteAfterDays = 60;

/// BR-USAGE-06: days "Not now" hides the invitation.
const usageInviteLaterDays = 30;

/// BR-USAGE-06: the invitation card shows from [usageInviteAfterDays] after
/// "since", only while counting is on, never after "Don't ask again" or a
/// share, and not within [usageInviteLaterDays] of "Not now".
bool showUsageInvite(UsageState state, DateTime today) {
  final since = state.since;
  if (!state.enabled || state.inviteNever || since == null) return false;
  if (today.difference(since).inDays < usageInviteAfterDays) return false;
  final later = state.inviteLater;
  return later == null ||
      today.difference(later).inDays >= usageInviteLaterDays;
}

/// Where "Send by email" addresses the summary (owner, 2026-12-06).
const developerEmail = 'provaldo.code@gmail.com';

/// A `mailto:` link that opens the user's email app with the summary filled
/// in; the user sends it (BR-USAGE-03). Spaces stay `%20`, not `+`.
Uri usageEmailUri({required String subject, required String body}) => Uri(
  scheme: 'mailto',
  path: developerEmail,
  query:
      'subject=${Uri.encodeComponent(subject)}'
      '&body=${Uri.encodeComponent(body)}',
);

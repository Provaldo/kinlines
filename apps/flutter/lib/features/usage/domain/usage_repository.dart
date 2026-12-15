import 'package:kinlines/features/usage/domain/usage.dart';

/// F-017 / ADR-0023: daily usage counts and their settings, on this phone only.
abstract interface class UsageRepository {
  /// Counts, whether counting is on and since when. Reactive.
  Stream<UsageState> watch();

  /// Adds 1 to [key] on [day] (local day as UTC midnight), unless counting
  /// is off (BR-USAGE-04). The first count sets "since" to [day].
  Future<void> increment(UsageKey key, DateTime day);

  /// BR-USAGE-04: off stops counting and keeps the counts; on carries on.
  Future<void> setEnabled({required bool enabled});

  /// BR-USAGE-04: deletes every count; counting starts again on [today].
  Future<void> reset(DateTime today);

  /// BR-USAGE-06: "Not now" on [today].
  Future<void> inviteLater(DateTime today);

  /// BR-USAGE-06: "Don't ask again", or the user shared.
  Future<void> inviteNever();

  /// A random id for this install's reports, made once and linked to
  /// nothing else: duplicates can be dropped and one install followed over
  /// weeks (owner, 2026-12-06). Device-only (BR-USAGE-05).
  Future<String> reportId();
}

import 'package:circles/features/interactions/domain/interaction.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:circles/features/people/domain/person_rules.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'interaction_rules.freezed.dart';

const maxInteractionNotesLength = 10000;

enum InteractionError { inFuture, tooLong }

@freezed
sealed class InteractionValidation with _$InteractionValidation {
  /// [draft] is cleaned (trimmed notes, empty → null).
  const factory valid(InteractionDraft draft) = InteractionValid;

  const factory invalid(InteractionError error) = InteractionInvalid;
}

/// BR-INT-01: medium + time (not in the future); notes optional, trimmed.
InteractionValidation validateInteraction(
  InteractionDraft input, {
  required DateTime now,
}) {
  final notes = input.notes?.trim();
  final draft = input.copyWith(notes: (notes?.isEmpty ?? true) ? null : notes);
  if (draft.occurredAt.isAfter(now)) {
    return const InteractionValidation.invalid(InteractionError.inFuture);
  }
  if ((draft.notes?.length ?? 0) > maxInteractionNotesLength) {
    return const InteractionValidation.invalid(InteractionError.tooLong);
  }
  return InteractionValidation.valid(draft);
}

/// BR-INT-02: newest first; same time → most recently created first.
List<Interaction> sortTimeline(Iterable<Interaction> items) =>
    [...items]..sort((a, b) {
      final byTime = b.occurredAt.compareTo(a.occurredAt);
      return byTime != 0 ? byTime : b.createdAt.compareTo(a.createdAt);
    });

/// A month of the timeline. `month` is the first day of the local month.
typedef TimelineMonth = ({DateTime month, List<Interaction> items});

/// BR-INT-02: newest month first, items newest first. [toLocal] converts a
/// UTC time to local time (injected so tests are timezone-independent).
List<TimelineMonth> groupByMonth(
  Iterable<Interaction> items, {
  required DateTime Function(DateTime utc) toLocal,
}) {
  final groups = <DateTime, List<Interaction>>{};
  for (final i in sortTimeline(items)) {
    final local = toLocal(i.occurredAt);
    groups.putIfAbsent(DateTime(local.year, local.month), () => []).add(i);
  }
  return [for (final e in groups.entries) (month: e.key, items: e.value)];
}

/// BR-INT-03: the latest time, or null when never contacted.
DateTime? lastContacted(Iterable<Interaction> items) => items.isEmpty
    ? null
    : items.map((i) => i.occurredAt).reduce((a, b) => a.isAfter(b) ? a : b);

@freezed
sealed class RelativeTime with _$RelativeTime {
  const factory today() = RelativeToday;
  const factory yesterday() = RelativeYesterday;
  const factory days(int count) = RelativeDays;
  const factory weeks(int count) = RelativeWeeks;
  const factory months(int count) = RelativeMonths;
  const factory overAYear() = RelativeOverAYear;
}

/// BR-INT-04: [day] and [today] are local calendar days (UTC-midnight values).
RelativeTime relativeTime(DateTime day, DateTime today) {
  final days = today.difference(day).inDays;
  if (days <= 0) return const RelativeTime.today();
  if (days == 1) return const RelativeTime.yesterday();
  if (days < 7) return RelativeTime.days(days);
  if (days < 30) return RelativeTime.weeks(days ~/ 7);
  if (days < 365) {
    final months = days ~/ 30;
    return RelativeTime.months(months > 11 ? 11 : months);
  }
  return const RelativeTime.overAYear();
}

int _byName(Person a, Person b) =>
    comparePeople(a.copyWith(isFavorite: false), b.copyWith(isFavorite: false));

/// BR-INT-05: favorites on top; within each group never-contacted first
/// (A–Z), then oldest last contact first, ties A–Z. [last] maps person id →
/// last contacted.
List<Person> sortByLongestSinceContact(
  Iterable<Person> people,
  Map<String, DateTime> last,
) => [...people]
  ..sort((a, b) {
    if (a.isFavorite != b.isFavorite) return a.isFavorite ? -1 : 1;
    final la = last[a.id];
    final lb = last[b.id];
    if (la == null && lb != null) return -1;
    if (la != null && lb == null) return 1;
    if (la != null && lb != null) {
      final byDate = la.compareTo(lb);
      if (byDate != 0) return byDate;
    }
    return _byName(a, b);
  });

/// BR-INT-07: non-archived people, most recently contacted first, then
/// never-contacted A–Z.
List<Person> pickerOrder(Iterable<Person> people, Map<String, DateTime> last) =>
    [
      for (final p in people)
        if (!p.isArchived) p,
    ]..sort((a, b) {
      final la = last[a.id];
      final lb = last[b.id];
      if (la != null && lb != null) return lb.compareTo(la);
      if (la != null) return -1;
      if (lb != null) return 1;
      return _byName(a, b);
    });

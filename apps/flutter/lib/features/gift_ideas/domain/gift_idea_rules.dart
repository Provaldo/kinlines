import 'package:kinlines/core/utils/text_normalize.dart';
import 'package:kinlines/features/gift_ideas/domain/gift_idea.dart';

const maxGiftIdeaLength = 200;

enum GiftIdeaError { required, tooLong }

/// BR-GIFT-01: the trimmed text, or why it can't be saved.
({String? text, GiftIdeaError? error}) validateGiftIdea(String input) {
  final text = input.trim();
  if (text.isEmpty) return (text: null, error: GiftIdeaError.required);
  if (text.length > maxGiftIdeaLength) {
    return (text: null, error: GiftIdeaError.tooLong);
  }
  return (text: text, error: null);
}

/// BR-GIFT-02: open ideas newest first, then given ones by given day, newest
/// first.
({List<GiftIdea> open, List<GiftIdea> given}) sortGiftIdeas(
  Iterable<GiftIdea> ideas,
) {
  final open = [
    for (final i in ideas)
      if (!i.isGiven) i,
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final given =
      [
        for (final i in ideas)
          if (i.isGiven) i,
      ]..sort((a, b) {
        final byDay = b.givenOn!.compareTo(a.givenOn!);
        return byDay != 0 ? byDay : b.createdAt.compareTo(a.createdAt);
      });
  return (open: open, given: given);
}

/// Suggestions for one person (BR-GIFT-03), in two groups.
typedef GiftSuggestions = ({List<String> fitting, List<String> other});

/// BR-GIFT-03: every idea of other people, one per normalised text (the
/// newest wins), minus texts [personId] already has, filtered by [typed]
/// (normalised "contains"). Ideas sharing a word of 3+ letters with
/// [interests] (the person's `like` and `hope` facts) come first; newest
/// first in each group; no cap.
GiftSuggestions giftSuggestions({
  required Iterable<GiftIdea> pool,
  required String personId,
  required Iterable<String> interests,
  String typed = '',
}) {
  final own = {
    for (final i in pool)
      if (i.personId == personId) normalizeSearch(i.text),
  };
  final newest = <String, GiftIdea>{};
  for (final i in pool) {
    if (i.personId == personId) continue;
    final key = normalizeSearch(i.text);
    if (key.isEmpty || own.contains(key)) continue;
    final seen = newest[key];
    if (seen == null || i.createdAt.isAfter(seen.createdAt)) newest[key] = i;
  }
  final query = normalizeSearch(typed);
  final interestWords = {for (final t in interests) ..._words(t)};
  final fitting = <GiftIdea>[];
  final other = <GiftIdea>[];
  for (final MapEntry(:key, :value) in newest.entries) {
    if (query.isNotEmpty && !key.contains(query)) continue;
    (_words(value.text).any(interestWords.contains) ? fitting : other).add(
      value,
    );
  }
  List<String> texts(List<GiftIdea> l) => [
    for (final i in l..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
      i.text,
  ];
  return (fitting: texts(fitting), other: texts(other));
}

Set<String> _words(String text) => {
  for (final w in normalizeSearch(text).split(' '))
    if (w.length >= 3) w,
};

/// Open ideas per person, for the Upcoming birthday hint (F-022).
Map<String, int> openGiftIdeaCounts(Iterable<GiftIdea> ideas) {
  final counts = <String, int>{};
  for (final i in ideas) {
    if (!i.isGiven) counts.update(i.personId, (n) => n + 1, ifAbsent: () => 1);
  }
  return counts;
}

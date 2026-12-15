import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/gift_ideas/domain/gift_idea.dart';
import 'package:kinlines/features/gift_ideas/domain/gift_idea_rules.dart';

void main() {
  final t0 = DateTime.utc(2026, 12);
  var seq = 0;
  GiftIdea idea(
    String person,
    String text, {
    int minutes = 0,
    DateTime? givenOn,
  }) => GiftIdea(
    id: 'g${seq++}',
    personId: person,
    text: text,
    createdAt: t0.add(Duration(minutes: minutes)),
    givenOn: givenOn,
  );

  group('BR-GIFT-01 validateGiftIdea', () {
    test('trims', () {
      expect(validateGiftIdea('  Hiking boots ').text, 'Hiking boots');
    });

    test('empty or blank is required', () {
      expect(validateGiftIdea('   ').error, GiftIdeaError.required);
    });

    test('200 characters is fine, 201 is too long', () {
      expect(validateGiftIdea('a' * 200).text, hasLength(200));
      expect(validateGiftIdea('a' * 201).error, GiftIdeaError.tooLong);
    });
  });

  test('BR-GIFT-02 open newest first; given by given day, newest first', () {
    final old = idea('p', 'Old', minutes: 1);
    final fresh = idea('p', 'Fresh', minutes: 2);
    final may = idea('p', 'May', givenOn: DateTime.utc(2026, 5, 12));
    final june = idea('p', 'June', givenOn: DateTime.utc(2026, 6));
    final sorted = sortGiftIdeas([old, may, fresh, june]);
    expect(sorted.open, [fresh, old]);
    expect(sorted.given, [june, may]);
  });

  group('BR-GIFT-03 giftSuggestions', () {
    test('AC2 ideas fitting the interests first, the rest after', () {
      final s = giftSuggestions(
        pool: [
          idea('bob', 'Hiking boots', minutes: 1),
          idea('cleo', 'Board game', minutes: 2),
        ],
        personId: 'ann',
        interests: ['Hiking in the mountains'],
      );
      expect(s.fitting, ['Hiking boots']);
      expect(s.other, ['Board game']);
    });

    test('no cap: all 30 ideas come back', () {
      final s = giftSuggestions(
        pool: [for (var i = 0; i < 30; i++) idea('bob', 'Idea $i', minutes: i)],
        personId: 'ann',
        interests: const [],
      );
      expect(s.other, hasLength(30));
      expect(s.other.first, 'Idea 29');
    });

    test('AC3 typed text filters with accents and case ignored', () {
      final s = giftSuggestions(
        pool: [
          idea('bob', 'Hiking boots'),
          idea('cleo', 'Board game'),
          idea('dan', 'Βιβλίο'),
          idea('eve', 'Scarf'),
        ],
        personId: 'ann',
        interests: const [],
        typed: 'BO',
      );
      expect(s.other, unorderedEquals(['Hiking boots', 'Board game']));
      final greek = giftSuggestions(
        pool: [idea('dan', 'Βιβλίο')],
        personId: 'ann',
        interests: const [],
        typed: 'βιβλιο',
      );
      expect(greek.other, ['Βιβλίο']);
    });

    test('de-duplicated by normalised text, the newest spelling wins', () {
      final s = giftSuggestions(
        pool: [
          idea('bob', 'board game', minutes: 1),
          idea('cleo', 'Board Game!', minutes: 2),
        ],
        personId: 'ann',
        interests: const [],
      );
      expect(s.other, ['Board Game!']);
    });

    test("texts the person already has are left out, even another's", () {
      final s = giftSuggestions(
        pool: [idea('ann', 'Scarf'), idea('bob', 'scarf'), idea('bob', 'Tea')],
        personId: 'ann',
        interests: const [],
      );
      expect(s.other, ['Tea']);
    });

    test('given ideas are in the pool too', () {
      final s = giftSuggestions(
        pool: [idea('bob', 'Tea', givenOn: DateTime.utc(2026, 5))],
        personId: 'ann',
        interests: const [],
      );
      expect(s.other, ['Tea']);
    });

    test('only words of 3+ letters match an interest', () {
      final s = giftSuggestions(
        pool: [idea('bob', 'Go kart day'), idea('cleo', 'Jazz records')],
        personId: 'ann',
        interests: ['go', 'Jazz!'],
      );
      expect(s.fitting, ['Jazz records']);
      expect(s.other, ['Go kart day']);
    });

    test('an empty pool gives no suggestions', () {
      final s = giftSuggestions(
        pool: const [],
        personId: 'ann',
        interests: const ['jazz'],
      );
      expect(s.fitting, isEmpty);
      expect(s.other, isEmpty);
    });
  });

  test('openGiftIdeaCounts counts only open ideas per person', () {
    expect(
      openGiftIdeaCounts([
        idea('ann', 'A'),
        idea('ann', 'B'),
        idea('ann', 'C', givenOn: DateTime.utc(2026, 5)),
        idea('bob', 'D'),
      ]),
      {'ann': 2, 'bob': 1},
    );
  });
}

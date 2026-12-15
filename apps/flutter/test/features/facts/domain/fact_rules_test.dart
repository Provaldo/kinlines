import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/facts/domain/fact_rules.dart';

final _t0 = DateTime.utc(2026);
var _seq = 0;

Fact _f(FactType type, {bool pinned = false, int day = 0}) => Fact(
  id: 'f${_seq++}',
  personId: 'p',
  type: type,
  body: 'x',
  pinned: pinned,
  createdAt: _t0.add(Duration(days: day)),
);

void main() {
  group('BR-FACT-01 validation', () {
    test('text is required (empty or spaces rejected)', () {
      for (final body in ['', '  \n ']) {
        expect(
          validateFact(FactDraft(type: FactType.like, body: body)),
          const FactValidation.invalid(FactError.bodyRequired),
        );
      }
    });

    test('trims, empty title becomes null', () {
      expect(
        validateFact(
          const FactDraft(type: FactType.dream, title: '  ', body: ' Fly '),
        ),
        const FactValidation.valid(
          FactDraft(type: FactType.dream, body: 'Fly'),
        ),
      );
    });

    test('rejects text longer than the maximum', () {
      expect(
        validateFact(
          FactDraft(type: FactType.other, body: 'x' * (maxFactBodyLength + 1)),
        ),
        const FactValidation.invalid(FactError.tooLong),
      );
    });
  });

  group('BR-FACT-02 ordering', () {
    test('pinned first, then by type order, newest first within a type', () {
      final likeOld = _f(FactType.like);
      final likeNew = _f(FactType.like, day: 2);
      final nickname = _f(FactType.nickname, day: 1);
      final pinnedFear = _f(FactType.fear, pinned: true);
      final health = _f(FactType.health, day: 5);
      expect(sortFacts([likeOld, health, likeNew, nickname, pinnedFear]), [
        pinnedFear,
        nickname,
        likeNew,
        likeOld,
        health,
      ]);
    });

    test('type order matches the data model', () {
      expect(FactType.values.map((t) => t.key), [
        'nickname',
        'inside_joke',
        'occupation',
        'education',
        'dream',
        'fear',
        'hope',
        'habit',
        'like',
        'dislike',
        'health',
        'important_info',
        'other',
      ]);
    });
  });

  group('BR-FACT-03 sensitive default', () {
    test('only Health is sensitive by default', () {
      for (final t in FactType.values) {
        expect(isSensitiveByDefault(t), t == FactType.health, reason: t.key);
      }
    });
  });
}

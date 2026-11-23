import 'package:circles/features/interactions/domain/interaction.dart';
import 'package:circles/features/interactions/domain/interaction_rules.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime.utc(2027, 3, 10, 12);
var _seq = 0;

Interaction _i(DateTime at, {int createdOffset = 0}) => Interaction(
  id: 'i${_seq++}',
  personId: 'p',
  medium: Medium.call,
  occurredAt: at,
  createdAt: _now.add(Duration(seconds: createdOffset)),
);

Person _p(String name, {bool fav = false, bool archived = false}) => Person(
  id: name,
  circleId: 'c',
  firstName: name,
  isFavorite: fav,
  archivedAt: archived ? _now : null,
  createdAt: DateTime.utc(2026),
);

void main() {
  group('BR-INT-01 validation', () {
    test('trims notes and keeps a past time', () {
      final at = _now.subtract(const Duration(days: 1));
      expect(
        validateInteraction(
          InteractionDraft(medium: Medium.message, occurredAt: at, notes: '  '),
          now: _now,
        ),
        InteractionValidation.valid(
          InteractionDraft(medium: Medium.message, occurredAt: at),
        ),
      );
    });

    test('rejects a time in the future', () {
      expect(
        validateInteraction(
          InteractionDraft(
            medium: Medium.call,
            occurredAt: _now.add(const Duration(minutes: 1)),
          ),
          now: _now,
        ),
        const InteractionValidation.invalid(InteractionError.inFuture),
      );
    });

    test('defaults: who reached out is unknown', () {
      expect(
        InteractionDraft(medium: Medium.call, occurredAt: _now).initiatedBy,
        Initiator.unknown,
      );
    });

    test('medium storage keys match the data model', () {
      expect(Medium.values.map((m) => m.key), [
        'call',
        'video_call',
        'message',
        'social_media',
        'email',
        'in_person',
        'other',
      ]);
    });
  });

  group('BR-INT-02 timeline', () {
    test('newest first; same time → most recently created first', () {
      final old = _i(DateTime.utc(2027));
      final a = _i(DateTime.utc(2027, 3, 5));
      final b = _i(DateTime.utc(2027, 3, 5), createdOffset: 5);
      expect(sortTimeline([old, a, b]), [b, a, old]);
    });

    test('grouped by local month, newest month first', () {
      final march = _i(DateTime.utc(2027, 3, 5, 12));
      final feb1 = _i(DateTime.utc(2027, 2, 20, 12));
      final feb2 = _i(DateTime.utc(2027, 2, 3, 12));
      final groups = groupByMonth([feb2, march, feb1], toLocal: (d) => d);
      expect(groups.map((g) => g.month), [
        DateTime(2027, 3),
        DateTime(2027, 2),
      ]);
      expect(groups[1].items, [feb1, feb2]);
    });

    test('month uses the local time, not UTC', () {
      // 23:30 UTC on 31 Jan is already February in UTC+2.
      final i = _i(DateTime.utc(2027, 1, 31, 23, 30));
      final groups = groupByMonth([
        i,
      ], toLocal: (d) => d.add(const Duration(hours: 2)));
      expect(groups.single.month, DateTime(2027, 2));
    });
  });

  group('BR-INT-03 last contacted', () {
    test('latest occurrence, or null', () {
      expect(lastContacted(const []), isNull);
      expect(
        lastContacted([_i(DateTime.utc(2027)), _i(DateTime.utc(2027, 2))]),
        DateTime.utc(2027, 2),
      );
    });
  });

  group('BR-INT-04 relative time', () {
    final today = DateTime.utc(2027, 3, 10);
    RelativeTime ago(int days) =>
        relativeTime(today.subtract(Duration(days: days)), today);

    test('bucket boundaries', () {
      expect(ago(0), const RelativeTime.today());
      expect(ago(1), const RelativeTime.yesterday());
      expect(ago(2), const RelativeTime.days(2));
      expect(ago(6), const RelativeTime.days(6));
      expect(ago(7), const RelativeTime.weeks(1));
      expect(ago(21), const RelativeTime.weeks(3));
      expect(ago(29), const RelativeTime.weeks(4));
      expect(ago(30), const RelativeTime.months(1));
      expect(ago(364), const RelativeTime.months(11));
      expect(ago(365), const RelativeTime.overAYear());
      expect(ago(900), const RelativeTime.overAYear());
    });
  });

  group('BR-INT-05 sort by longest since contact', () {
    test(
      'never contacted first (A–Z), then oldest contact; favorites on top',
      () {
        final ann = _p('Ann');
        final bob = _p('Bob');
        final cleo = _p('Cleo');
        final dan = _p('Dan');
        final zoeFav = _p('Zoe', fav: true);
        final ellaFav = _p('Ella', fav: true);
        final last = <String, DateTime>{
          'Ann': DateTime.utc(2027, 3),
          'Bob': DateTime.utc(2026, 12),
          'Zoe': DateTime.utc(2027),
        };
        expect(
          sortByLongestSinceContact([
            ann,
            bob,
            cleo,
            dan,
            zoeFav,
            ellaFav,
          ], last).map((p) => p.firstName),
          ['Ella', 'Zoe', 'Cleo', 'Dan', 'Bob', 'Ann'],
        );
      },
    );
  });

  group('BR-INT-07 person picker order', () {
    test('most recently contacted first, then never A–Z, no archived', () {
      final last = <String, DateTime>{
        'Ann': DateTime.utc(2027),
        'Bob': DateTime.utc(2027, 3),
      };
      expect(
        pickerOrder([
          _p('Zed'),
          _p('Ann'),
          _p('Bob'),
          _p('Cy'),
          _p('Old', archived: true),
        ], last).map((p) => p.firstName),
        ['Bob', 'Ann', 'Cy', 'Zed'],
      );
    });
  });
}

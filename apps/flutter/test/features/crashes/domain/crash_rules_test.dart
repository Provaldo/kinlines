import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/crashes/domain/crash_rules.dart';

const _trace = '''
#0      StoredDate.parse (package:kinlines/features/dates/domain/important_date.dart:32:7)
#1      DriftDatesRepository.toDomain (package:kinlines/features/dates/data/drift_dates_repository.dart:104:11)
#2      MappedListIterable.elementAt (dart:_internal/iterable.dart:442:31)
#3      ListIterator.moveNext (dart:_internal/iterable.dart:371:26)
<asynchronous suspension>
#4      _RootZone.runUnary (dart:async/zone.dart:1849:54)
#5      _FutureListener.handleValue (dart:async/future_impl.dart:224:18)
#6      StatelessElement.build (package:flutter/src/widgets/framework.dart:5799:49)
#7      ComponentElement.performRebuild (package:flutter/src/widgets/framework.dart:5733:15)
#8      Foo.bar (file:///data/user/0/app.kinlines/cache/x.dart:1:1)
#9      <anonymous closure> (package:kinlines/app/bootstrap.dart:40)
''';

const _repoFrame =
    'kinlines/features/dates/data/drift_dates_repository.dart:104 '
    'DriftDatesRepository.toDomain';

CrashEntry _entry(String sig, String last, {int count = 1}) => CrashEntry(
  signature: sig,
  type: 'StateError',
  frames: const [],
  count: count,
  first: last,
  last: last,
);

void main() {
  group('BR-CRASH-01 what is kept', () {
    test('app frames keep file, line and function; others only the name', () {
      expect(cleanFrames(_trace), [
        'kinlines/features/dates/domain/important_date.dart:32 StoredDate.parse',
        _repoFrame,
        'dart:_internal',
        'dart:async',
        'package:flutter',
        '?',
        'kinlines/app/bootstrap.dart:40 <anonymous closure>',
      ]);
    });

    test('device paths, odd lines and SDK paths never pass through', () {
      final frames = cleanFrames(
        '#0 x (file:///storage/emulated/0/Μαρία.txt:1:1)\n'
        'garbage line with a name: Μαρία\n'
        '#1 y (org-dartlang-sdk:///sdk/lib/async/zone.dart:10:3)',
      );
      expect(frames, ['?', 'dart:async']);
      expect(frames.join(), isNot(contains('Μαρία')));
    });

    test('at most 30 frames; no trace gives none', () {
      final long = [
        for (var i = 0; i < 50; i++) '#$i f$i (package:kinlines/a.dart:$i:1)',
      ].join('\n');
      expect(cleanFrames(long), hasLength(maxCrashFrames));
      expect(cleanFrames(null), isEmpty);
    });

    test('the type, never the message', () {
      expect(cleanType(StateError('Μαρία Παπαδοπούλου')), 'StateError');
      expect(
        cleanType(const FormatException('x', 'secret')),
        'FormatException',
      );
    });
  });

  group('BR-CRASH-02 grouping and limits', () {
    test('the same error twice is one entry with count 2', () {
      final frames = cleanFrames(_trace);
      var log = recordCrash(
        const [],
        type: 'StateError',
        frames: frames,
        day: '2026-12-10',
        app: '0.1.0 (1)',
      );
      log = recordCrash(
        log,
        type: 'StateError',
        frames: frames,
        day: '2026-12-12',
        app: '0.1.0 (2)',
      );
      expect(log, hasLength(1));
      expect(log.single.count, 2);
      expect(log.single.first, '2026-12-10');
      expect(log.single.last, '2026-12-12');
      expect(log.single.app, '0.1.0 (2)');
    });

    test('a different type or place is a new entry', () {
      final frames = cleanFrames(_trace);
      var log = recordCrash(
        const [],
        type: 'StateError',
        frames: frames,
        day: '2026-12-10',
      );
      log = recordCrash(
        log,
        type: 'RangeError',
        frames: frames,
        day: '2026-12-10',
      );
      log = recordCrash(
        log,
        type: 'StateError',
        frames: frames.skip(1).toList(),
        day: '2026-12-10',
      );
      expect(log, hasLength(3));
    });

    test('the 21st distinct error drops the one seen longest ago', () {
      final log = [
        for (var i = 1; i <= maxCrashEntries; i++)
          _entry('s$i', '2026-12-${i.toString().padLeft(2, '0')}'),
      ];
      final next = recordCrash(
        log,
        type: 'NewError',
        frames: const [],
        day: '2026-12-25',
      );
      expect(next, hasLength(maxCrashEntries));
      expect(next.map((e) => e.signature), isNot(contains('s1')));
      expect(next.last.type, 'NewError');
    });

    test('entries not seen for 90 days are dropped', () {
      final log = [_entry('old', '2026-09-16'), _entry('kept', '2026-09-17')];
      expect(pruneCrashes(log, '2026-12-16').map((e) => e.signature), ['kept']);
    });

    test('entries survive a JSON round trip', () {
      final e = recordCrash(
        const [],
        type: 'StateError',
        frames: cleanFrames(_trace),
        day: '2026-12-10',
        app: '0.1.0 (1)',
      ).single;
      final back = CrashEntry.fromJson(
        jsonDecode(jsonEncode(e.toJson())) as Map<String, Object?>,
      );
      expect(back.toJson(), e.toJson());
    });
  });

  group('BR-CRASH-03 the report', () {
    final entries = recordCrash(
      const [],
      type: 'StateError',
      frames: const ['kinlines/a.dart:1 f'],
      day: '2026-12-10',
      app: '0.1.0 (1)',
    );

    test('format 1 with the comment trimmed; no comment, no field', () {
      final json = jsonDecode(
        crashReportJson(
          entries: entries,
          reportId: 'r',
          flavor: 'prod',
          platform: 'android',
          sent: '2026-12-16',
          app: '0.1.0 (1)',
          os: 'Android 16 (API 36)',
          comment: '  I was saving a date  ',
        ),
      ) as Map<String, Object?>;
      expect(json, {
        'format': 1,
        'report': 'r',
        'app': '0.1.0 (1)',
        'flavor': 'prod',
        'platform': 'android',
        'os': 'Android 16 (API 36)',
        'sent': '2026-12-16',
        'problems': [
          {
            'type': 'StateError',
            'count': 1,
            'first': '2026-12-10',
            'last': '2026-12-10',
            'app': '0.1.0 (1)',
            'frames': ['kinlines/a.dart:1 f'],
          },
        ],
        'comment': 'I was saving a date',
      });
      final bare = jsonDecode(
        crashReportJson(
          entries: entries,
          reportId: 'r',
          flavor: 'dev',
          platform: 'ios',
          sent: '2026-12-16',
          comment: '   ',
        ),
      ) as Map<String, Object?>;
      expect(bare.containsKey('comment'), isFalse);
      expect(bare['app'], isNull);
    });
  });
}

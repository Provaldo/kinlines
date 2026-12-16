import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/crashes/data/crash_log.dart';

/// ADR-0028: the crash log file and the recorder.
void main() {
  late Directory dir;
  late CrashLog log;
  var now = DateTime(2026, 12, 16, 10);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('crash_log_test');
    log = CrashLog(File('${dir.path}/${CrashLog.fileName}'));
    now = DateTime(2026, 12, 16, 10);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  CrashRecorder recorder() =>
      CrashRecorder(log: log, clock: Clock(() => now))
        ..appVersion = '0.1.0 (1)';

  test('BR-CRASH-01/02 an error is stored by type and place, not message', () {
    final r = recorder();
    for (var i = 0; i < 2; i++) {
      r.record(StateError('Μαρία, 6912345678'), StackTrace.current);
    }
    final entries = log.read();
    expect(entries, hasLength(1));
    expect(entries.single.type, 'StateError');
    expect(entries.single.count, 2);
    expect(entries.single.first, '2026-12-16');
    expect(entries.single.app, '0.1.0 (1)');
    final file = File('${dir.path}/${CrashLog.fileName}').readAsStringSync();
    expect(file, isNot(contains('Μαρία')));
    expect(file, isNot(contains('6912345678')));
    expect(file, isNot(contains(dir.path)));
  });

  test('a broken file reads as empty and is replaced by the next record', () {
    File('${dir.path}/${CrashLog.fileName}').writeAsStringSync('{not json');
    expect(log.read(), isEmpty);
    recorder().record(ArgumentError(), StackTrace.current);
    expect(log.read(), hasLength(1));
  });

  test('BR-CRASH-02 prune at start-up drops old entries', () {
    now = DateTime(2026, 6);
    recorder().record(ArgumentError(), null);
    now = DateTime(2026, 12, 16);
    recorder().prune();
    expect(log.read(), isEmpty);
    expect(File('${dir.path}/${CrashLog.fileName}').existsSync(), isFalse);
  });

  test('clear removes the file', () {
    recorder().record(ArgumentError(), null);
    log.clear();
    expect(log.read(), isEmpty);
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/features/crashes/domain/crash_rules.dart';

/// The crash log (ADR-0028): a small JSON file in the app's private support
/// folder, outside the encrypted database (which may be what failed). It
/// holds no personal data (BR-CRASH-01), is never in a backup and is erased
/// by Delete all data (BR-CRASH-04). Sync IO: it runs inside error handlers.
class CrashLog {
  const new(File this._file);

  /// Always empty, writes nothing: the tour's sandbox (F-014) never shows or
  /// changes the real log.
  const new none() : _file = null;

  final File? _file;

  static const fileName = 'crash_log.json';

  /// The entries; an unreadable file counts as empty (and is replaced on the
  /// next write).
  List<CrashEntry> read() {
    final file = _file;
    if (file == null) return const [];
    try {
      if (!file.existsSync()) return const [];
      final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      return [
        for (final e in json['entries']! as List<Object?>)
          CrashEntry.fromJson(e! as Map<String, Object?>),
      ];
    } on Object catch (e) {
      AppLogger.error('crashes: the log could not be read (${e.runtimeType})');
      return const [];
    }
  }

  void write(List<CrashEntry> entries) {
    final file = _file;
    if (file == null) return;
    if (entries.isEmpty) return clear();
    // Written next to it, then renamed: a crash mid-write never leaves half a
    // file.
    File('${file.path}.tmp')
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(
        jsonEncode({
          'version': 1,
          'entries': [for (final e in entries) e.toJson()],
        }),
        flush: true,
      )
      ..renameSync(file.path);
  }

  void clear() {
    final file = _file;
    if (file != null && file.existsSync()) file.deleteSync();
  }
}

/// Records errors into a [CrashLog] (BR-CRASH-01/02). Never throws: a
/// failure to record must not hide the error itself.
class CrashRecorder {
  new({required this._log, required this._clock});

  final CrashLog _log;
  final Clock _clock;

  /// The app version, once known (read at start-up).
  String? appVersion;

  void record(Object error, StackTrace? stack) {
    try {
      _log.write(
        recordCrash(
          _log.read(),
          type: cleanType(error),
          frames: cleanFrames(stack?.toString()),
          day: _today(),
          app: appVersion,
        ),
      );
    } on Object catch (e) {
      AppLogger.error('crashes: recording failed (${e.runtimeType})');
    }
  }

  /// BR-CRASH-02, at start-up.
  void prune() {
    try {
      final log = _log.read();
      final kept = pruneCrashes(log, _today());
      if (kept.length != log.length) _log.write(kept);
    } on Object catch (e) {
      AppLogger.error('crashes: pruning failed (${e.runtimeType})');
    }
  }

  String _today() {
    final d = _clock.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }
}

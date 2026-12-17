import 'dart:convert';

/// One recorded problem (BR-CRASH-01/02): the error's type and where in the
/// code it happened, never its message.
class CrashEntry {
  const new({
    required this.signature,
    required this.type,
    required this.frames,
    required this.count,
    required this.first,
    required this.last,
    this.app,
  });

  factory fromJson(Map<String, Object?> json) => CrashEntry(
    signature: json['signature']! as String,
    type: json['type']! as String,
    frames: [for (final f in json['frames']! as List<Object?>) f! as String],
    count: json['count']! as int,
    first: json['first']! as String,
    last: json['last']! as String,
    app: json['app'] as String?,
  );

  /// Type + top app frames: the same bug always gets the same one.
  final String signature;

  /// `runtimeType` of the error, e.g. `StateError`.
  final String type;

  /// Cleaned frames ([cleanFrames]).
  final List<String> frames;
  final int count;

  /// Local days `YYYY-MM-DD`.
  final String first;
  final String last;

  /// The app version when it last happened, e.g. `0.1.0 (1)`.
  final String? app;

  Map<String, Object?> toJson() => {
    'signature': signature,
    'type': type,
    'frames': frames,
    'count': count,
    'first': first,
    'last': last,
    'app': app,
  };
}

/// BR-CRASH-02: at most this many entries; the oldest goes first.
const maxCrashEntries = 20;

/// BR-CRASH-02: entries not seen for this many days are dropped.
const crashRetentionDays = 90;

/// Frames kept per entry (crash-report-format.md).
const maxCrashFrames = 30;

/// App frames in the signature.
const _signatureFrames = 5;

/// The longest type name kept; longer or odd ones become `?`.
const _maxTypeLength = 80;

/// BR-CRASH-03: the user's comment, as in the usage report.
const maxCrashCommentChars = 2000;

final _frameLine = RegExp(r'^#\d+\s+(.+?)\s+\((.+)\)$');
final _location = RegExp(r'^(.*?)(?::(\d+))?(?::(\d+))?$');
final _appPath = RegExp(r'^package:kinlines/([a-z0-9_/]+\.dart)$');
final _package = RegExp('^package:([a-z0-9_]+)/');
final _dartLib = RegExp('^dart:([a-z_]+)');
final _function = RegExp(r'^[A-Za-z0-9_.<>$ ]{1,120}$');
final _typeName = RegExp(r'^[A-Za-z_$][A-Za-z0-9_$<>, ?]*$');

/// BR-CRASH-01: the stack frames without anything but code locations.
///
/// Kinlines' own frames keep file, line and function
/// (`kinlines/features/x/y.dart:32 Foo.bar`); other packages and the SDK are
/// reduced to their name (`package:flutter`, `dart:async`), repeats of those
/// folded into one. Anything else (a native frame, an odd line) becomes `?`.
List<String> cleanFrames(String? stackTrace) {
  if (stackTrace == null) return const [];
  final out = <String>[];
  for (final raw in const LineSplitter().convert(stackTrace)) {
    final line = raw.trim();
    if (line.isEmpty || line == '<asynchronous suspension>') continue;
    final frame = _cleanFrame(line) ?? '?';
    if (!frame.startsWith('kinlines/') && out.lastOrNull == frame) continue;
    out.add(frame);
    if (out.length == maxCrashFrames) break;
  }
  return out;
}

String? _cleanFrame(String line) {
  final m = _frameLine.firstMatch(line);
  if (m == null) return null;
  final function = m[1]!;
  final loc = _location.firstMatch(m[2]!)!;
  final uri = loc[1]!;
  if (_appPath.firstMatch(uri) case final app?) {
    final lineNo = loc[2];
    final name = _function.hasMatch(function) ? function : '?';
    return 'kinlines/${app[1]}${lineNo == null ? '' : ':$lineNo'} $name';
  }
  if (_package.firstMatch(uri) case final pkg?) return 'package:${pkg[1]}';
  if (_dartLib.firstMatch(uri) case final lib?) return 'dart:${lib[1]}';
  // The SDK as the VM names it in AOT builds.
  if (uri.startsWith('org-dartlang-sdk:')) {
    final lib = RegExp('/lib/([a-z_]+)/').firstMatch(uri);
    return lib == null ? null : 'dart:${lib[1]}';
  }
  return null;
}

/// BR-CRASH-01: the error's type, or `?` when it isn't a plain name.
String cleanType(Object error) {
  final name = error.runtimeType.toString();
  return name.length <= _maxTypeLength && _typeName.hasMatch(name) ? name : '?';
}

/// BR-CRASH-02: type + the top app frames (all frames when none is ours).
String crashSignature(String type, List<String> frames) {
  final app = frames.where((f) => f.startsWith('kinlines/')).toList();
  final top = (app.isEmpty ? frames : app).take(_signatureFrames);
  return [type, ...top].join('|');
}

/// BR-CRASH-02: [log] with one more occurrence on [day] (a local day).
List<CrashEntry> recordCrash(
  List<CrashEntry> log, {
  required String type,
  required List<String> frames,
  required String day,
  String? app,
}) {
  final signature = crashSignature(type, frames);
  final i = log.indexWhere((e) => e.signature == signature);
  if (i >= 0) {
    final e = log[i];
    return [...log]
      ..[i] = CrashEntry(
        signature: signature,
        type: type,
        frames: frames,
        count: e.count + 1,
        first: e.first,
        last: day,
        app: app ?? e.app,
      );
  }
  final added = [
    ...log,
    CrashEntry(
      signature: signature,
      type: type,
      frames: frames,
      count: 1,
      first: day,
      last: day,
      app: app,
    ),
  ];
  if (added.length <= maxCrashEntries) return added;
  // The one seen longest ago goes first.
  final oldest = added.reduce((a, b) => a.last.compareTo(b.last) <= 0 ? a : b);
  return added..remove(oldest);
}

/// BR-CRASH-02: drops entries not seen for [crashRetentionDays] days before
/// [today] (local `YYYY-MM-DD`).
List<CrashEntry> pruneCrashes(List<CrashEntry> log, String today) {
  // UTC midnights: a daylight-saving change can't shift a day.
  DateTime day(String d) => DateTime.parse('${d}T00:00:00Z');
  final cutoff = day(today).subtract(const Duration(days: crashRetentionDays));
  return [
    for (final e in log)
      if (!day(e.last).isBefore(cutoff)) e,
  ];
}

/// What is sent (crash-report-format.md, format 1), with its comment.
String crashReportJson({
  required List<CrashEntry> entries,
  required String reportId,
  required String flavor,
  required String platform,
  required String sent,
  String? app,
  String? os,
  String comment = '',
}) {
  final trimmed = comment.trim();
  return const JsonEncoder.withIndent('  ').convert({
    'format': 1,
    'report': reportId,
    'app': app,
    'flavor': flavor,
    'platform': platform,
    'os': os,
    'sent': sent,
    'problems': [
      for (final e in entries)
        {
          'type': e.type,
          'count': e.count,
          'first': e.first,
          'last': e.last,
          'app': e.app,
          'frames': e.frames,
        },
    ],
    if (trimmed.isNotEmpty) 'comment': trimmed,
  });
}

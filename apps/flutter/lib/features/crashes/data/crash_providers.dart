import 'package:kinlines/features/crashes/data/crash_log.dart';
import 'package:kinlines/features/crashes/domain/crash_rules.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'crash_providers.g.dart';

/// The crash log file (ADR-0028). `bootstrap` overrides it with the real
/// file in the app's support folder; tests use a temporary one.
@Riverpod(keepAlive: true)
CrashLog crashLog(Ref ref) =>
    throw UnimplementedError('crashLogProvider is overridden at start-up');

/// The recorded problems, read when Problem reports needs them (errors are
/// recorded outside Riverpod, so this re-reads on [CrashEntries.refresh]).
@Riverpod(keepAlive: true)
class CrashEntries extends _$CrashEntries {
  @override
  List<CrashEntry> build() => ref.watch(crashLogProvider).read();

  void refresh() => state = ref.read(crashLogProvider).read();

  /// After a successful send or Delete (BR-CRASH-03).
  void clear() {
    ref.read(crashLogProvider).clear();
    state = const [];
  }

  /// After a send: only the entries that were sent go. One that happened
  /// again meanwhile (a higher count) stays, to be sent next time.
  void removeSent(List<CrashEntry> sent) {
    final log = ref.read(crashLogProvider);
    final gone = {for (final e in sent) e.signature: e.count};
    final left = [
      for (final e in log.read())
        if (gone[e.signature] != e.count) e,
    ];
    log.write(left);
    state = left;
  }
}

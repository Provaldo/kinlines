import 'dart:io';

import 'package:kinlines/core/platform/backup_files.dart';

/// [BackupFiles] on a temporary folder: records saves and shares, and
/// "picks" whatever [nextPick] is.
class FakeBackupFiles implements BackupFiles {
  new() : dir = Directory.systemTemp.createTempSync('circles_backup_files');

  final Directory dir;

  /// Copies of what was saved / shared (the app deletes its own file).
  final saved = <File>[];
  final shared = <File>[];

  /// The types [shareAll] sent, in order.
  final sharedTypes = <String>[];

  /// The names [saveAs] was asked for, in order.
  final savedNames = <String>[];

  /// What the "save file" screen answers.
  bool saveSucceeds = true;

  /// The file the picker returns (copied, like the real picker).
  File? nextPick;

  @override
  Future<Directory> workDir() async {
    // Sync IO: real async IO never finishes inside testWidgets' fake time.
    return Directory('${dir.path}/work')..createSync(recursive: true);
  }

  @override
  Future<bool> saveAs(File file, String name) async {
    savedNames.add(name);
    if (!saveSucceeds) return false;
    saved.add(file.copySync('${dir.path}/saved-${saved.length}-$name'));
    return true;
  }

  @override
  Future<void> share(File file, String name) async {
    shared.add(file.copySync('${dir.path}/shared-${shared.length}-$name'));
  }

  @override
  Future<void> shareAll(List<SharedFile> files) async {
    for (final f in files) {
      shared.add(
        f.file.copySync('${dir.path}/shared-${shared.length}-${f.name}'),
      );
    }
    sharedTypes.addAll([for (final f in files) f.mimeType]);
  }

  @override
  Future<File?> pick() async {
    final source = nextPick;
    if (source == null) return null;
    final work = await workDir();
    return source.copySync('${work.path}/picked.circlesbackup');
  }

  void dispose() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}

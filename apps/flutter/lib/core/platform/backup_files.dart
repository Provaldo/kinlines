import 'dart:io';

import 'package:flutter/services.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Where backup files go in and out (F-013, ADR-0021): the system's own
/// save / open screens and the share sheet. Circles sends nothing itself.
/// Overridden in tests with a fake.
abstract interface class BackupFiles {
  /// A private folder for temporary backup files (app cache).
  Future<Directory> workDir();

  /// The system "save file" screen. True when the user saved it.
  Future<bool> saveAs(File file, String name);

  /// The share sheet (e.g. email it to myself).
  Future<void> share(File file, String name);

  /// The share sheet with several files at once (F-023 export), each with
  /// its type so Calendar or Contacts can open it.
  Future<void> shareAll(List<SharedFile> files);

  /// The system file picker; a private copy of the picked file, or null.
  Future<File?> pick();
}

/// A file for [BackupFiles.shareAll]: where it is, the name it travels
/// under and its type (`text/calendar`, …).
typedef SharedFile = ({File file, String name, String mimeType});

/// Android: `ACTION_CREATE_DOCUMENT` / `ACTION_OPEN_DOCUMENT` in
/// `MainActivity.kt`; iOS: `UIDocumentPickerViewController` in
/// `SceneDelegate.swift`. Channel `app.kinlines/files`.
class ChannelBackupFiles implements BackupFiles {
  const new();

  static const _channel = MethodChannel('app.kinlines/files');

  @override
  Future<Directory> workDir() async {
    final dir = Directory(
      p.join((await getTemporaryDirectory()).path, 'backups'),
    );
    return await dir.create(recursive: true);
  }

  @override
  Future<bool> saveAs(File file, String name) async {
    try {
      return await _channel.invokeMethod<bool>('saveAs', {
            'path': file.path,
            'name': name,
          }) ??
          false;
    } on PlatformException catch (e) {
      AppLogger.error('files: saving a backup failed', error: e);
      return false;
    }
  }

  @override
  Future<void> share(File file, String name) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/octet-stream')],
          fileNameOverrides: [name],
        ),
      );
    } on Object catch (e) {
      AppLogger.error('files: sharing a backup failed', error: e);
    }
  }

  @override
  Future<void> shareAll(List<SharedFile> files) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            for (final f in files) XFile(f.file.path, mimeType: f.mimeType),
          ],
          fileNameOverrides: [for (final f in files) f.name],
        ),
      );
    } on Object catch (e) {
      AppLogger.error('files: sharing an export failed', error: e);
    }
  }

  @override
  Future<File?> pick() async {
    try {
      final dir = await workDir();
      final path = await _channel.invokeMethod<String>('pick', {
        'dir': dir.path,
      });
      return path == null ? null : File(path);
    } on PlatformException catch (e) {
      AppLogger.error('files: opening a backup failed', error: e);
      return null;
    }
  }
}

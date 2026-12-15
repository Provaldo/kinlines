import 'package:kinlines/core/utils/text_normalize.dart';

/// Backup file format (ADR-0021). Bump only with a reader for the old one.
const backupFormatVersion = 1;

/// File extension of a backup (F-013).
const backupExtension = 'kinlinesbackup';

/// BR-BACKUP-01: shortest backup password.
const minBackupPasswordLength = 8;

/// BR-BACKUP-05: settings that never leave or enter this phone through a
/// backup (security and device ones).
const deviceOnlySettingKeys = {
  'app_lock_enabled',
  'app_lock_method',
  'app_lock_timeout_seconds',
  'hide_in_recents',
  'install_id',
  'last_backup_at',
  'reminder_permission_asked',
  // The random report id is per install (F-017 change 6).
  'usage_report_id',
};

/// BR-USAGE-05: usage settings, in the backup with `usage_counts` and
/// restored with them only when the user ticks Usage numbers (never with
/// Settings).
const usageSettingKeys = {
  'usage_enabled',
  'usage_since',
  'usage_invite',
  'usage_invite_later',
};

/// File name for a backup made on [day], e.g.
/// `kinlines-backup-2026-11-25.kinlinesbackup`. Opening never checks the
/// extension, so files from before ADR-0026 (`.circlesbackup`) still restore.
String backupFileName(DateTime day) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'kinlines-backup-${day.year}-${two(day.month)}-${two(day.day)}'
      '.$backupExtension';
}

enum PasswordProblem { tooShort, mismatch }

/// BR-BACKUP-01: why [password] / [repeat] can't protect a backup.
PasswordProblem? checkBackupPassword(String password, String repeat) {
  if (password.length < minBackupPasswordLength) {
    return PasswordProblem.tooShort;
  }
  if (password != repeat) return PasswordProblem.mismatch;
  return null;
}

/// BR-BACKUP-04 / BR-DATA-02: the typed word matches [word], ignoring case,
/// accents and surrounding spaces (Greek «αντικατασταση» matches
/// «ΑΝΤΙΚΑΤΑΣΤΑΣΗ»).
bool confirmationMatches(String typed, String word) =>
    typed.trim().isNotEmpty && normalizeText(typed) == normalizeText(word);

/// What a backup file says about itself (`backup_info`, ADR-0021).
class BackupInfo {
  const new({
    required this.formatVersion,
    required this.schemaVersion,
    required this.createdAt,
    required this.installId,
    required this.counts,
    this.hasUsage = false,
  });

  final int formatVersion;
  final int schemaVersion;

  /// UTC.
  final DateTime createdAt;
  final String installId;

  /// Rows per table (soft-deleted rows not counted).
  final Map<String, int> counts;

  int count(String table) => counts[table] ?? 0;

  /// The backup holds usage numbers (BR-USAGE-05); older ones don't.
  final bool hasUsage;
}

/// Why a backup can't be restored (BR-BACKUP-06).
enum BackupProblem {
  /// Wrong password, or not a Kinlines backup at all.
  unreadable,

  /// Made by a newer Kinlines: update the app first.
  tooNew,
}

class BackupException implements Exception {
  const new(this.problem);

  final BackupProblem problem;

  @override
  String toString() => 'BackupException(${problem.name})';
}

/// What a restore changed (shown in the snackbar, F-013).
class RestoreSummary {
  const new({required this.peopleAdded, required this.peopleUpdated});

  final int peopleAdded;
  final int peopleUpdated;
}

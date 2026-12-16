import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/backup/data/backup_providers.dart';
import 'package:kinlines/features/backup/presentation/backup_flows.dart';
import 'package:kinlines/features/export/presentation/export_screen.dart';
import 'package:material_ui/material_ui.dart';

/// "Last backup: Nov 25, 2026" / "No backup yet" (F-013).
String lastBackupLabel(BuildContext context, DateTime? at) {
  final l10n = context.l10n;
  if (at == null) return l10n.settings_backupNever;
  final locale = Localizations.localeOf(context).toLanguageTag();
  return l10n.settings_backupLast(
    DateFormat.yMMMd(locale).format(at.toLocal()),
  );
}

/// Settings → Backup & data (F-013). Test ids: `screen-backup`,
/// `backup-now`, `settings-export` (F-023), `backup-restore`,
/// `backup-delete-all`.
class BackupScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.tokens.colors;
    final last = ref.watch(lastBackupProvider).value;
    return TestId(
      'screen-backup',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.backup_title)),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TestId(
                'backup-now',
                child: ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: Text(l10n.backup_now),
                  subtitle: Text(
                    '${l10n.backup_nowHelp}\n${lastBackupLabel(context, last)}',
                  ),
                  isThreeLine: true,
                  onTap: () => startBackup(context, ref),
                ),
              ),
              TestId(
                'settings-export',
                child: ListTile(
                  leading: const Icon(Icons.ios_share_rounded),
                  title: Text(l10n.backup_export),
                  subtitle: Text(l10n.backup_exportHelp),
                  onTap: () => startExport(context, ref),
                ),
              ),
              TestId(
                'backup-restore',
                child: ListTile(
                  leading: const Icon(Icons.settings_backup_restore_rounded),
                  title: Text(l10n.backup_restore),
                  subtitle: Text(l10n.backup_restoreHelp),
                  onTap: () => startRestore(context, ref),
                ),
              ),
              const Divider(),
              TestId(
                'backup-delete-all',
                child: ListTile(
                  leading: const Icon(Icons.delete_forever_outlined),
                  iconColor: c.error,
                  textColor: c.error,
                  title: Text(l10n.backup_deleteAll),
                  subtitle: Text(l10n.backup_deleteAllHelp),
                  onTap: () => startDeleteAll(context, ref),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/router/app_router.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/app_lock/presentation/app_lock_controller.dart';
import 'package:kinlines/features/app_lock/presentation/lock_screen.dart';
import 'package:kinlines/features/backup/data/backup_providers.dart';
import 'package:kinlines/features/backup/domain/backup_rules.dart';
import 'package:kinlines/features/backup/presentation/backup_password_screen.dart';
import 'package:kinlines/features/backup/presentation/restore_screen.dart';
import 'package:kinlines/features/backup/presentation/typed_confirm_screen.dart';
import 'package:kinlines/features/crashes/data/crash_providers.dart';
import 'package:material_ui/material_ui.dart';

/// F-013 AC1 / AC12: asks for the lock, then Back up now.
Future<void> startBackup(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  if (!await confirmIdentity(context, ref) || !context.mounted) return;
  if (await BackupPasswordScreen.show(context)) {
    messenger.showSnackBar(appSnackBar(message: l10n.backup_saved));
  }
}

/// F-013 AC3–AC10: pick a file, unlock it with its password, then merge or
/// replace on the restore screen.
Future<void> startRestore(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final service = ref.read(backupServiceProvider);
  final file = await ref.read(backupFilesProvider).pick();
  if (file == null || !context.mounted) return;
  try {
    final opened = await showDialog<OpenedBackup>(
      context: context,
      builder: (_) => _BackupPasswordDialog(file: file),
    );
    if (opened == null || !context.mounted) return;
    final summary = await RestoreScreen.show(context, opened);
    if (summary != null) {
      messenger.showSnackBar(
        appSnackBar(
          message: l10n.restore_done(
            summary.peopleAdded,
            summary.peopleUpdated,
          ),
        ),
      );
    }
  } finally {
    await service.discard(file);
  }
}

/// BR-DATA-02: typed confirmation, the lock (unless [fromLockScreen], where
/// it is the way out of a forgotten PIN, BR-LOCK-05), then a fresh install.
Future<bool> startDeleteAll(
  BuildContext context,
  WidgetRef ref, {
  bool fromLockScreen = false,
}) async {
  final l10n = context.l10n;
  final confirmed = await TypedConfirmScreen.show(
    context,
    TypedConfirmScreen(
      testId: 'screen-confirm-delete-all',
      title: l10n.deleteAll_title,
      body: l10n.deleteAll_body,
      word: l10n.deleteAll_word,
      actionLabel: l10n.deleteAll_action,
      onBackUpFirst: fromLockScreen ? null : (c) => startBackup(c, ref),
    ),
  );
  if (!confirmed || !context.mounted) return false;
  if (!fromLockScreen && !await confirmIdentity(context, ref)) return false;

  await ref.read(backupServiceProvider).deleteAll();
  // BR-CRASH-04: the crash log goes too.
  ref.read(crashEntriesProvider.notifier).clear();
  await ref.read(appLockProvider.notifier).forgetAll();
  // The app is back to its first screen, empty: that's the confirmation.
  ref.read(appRouterProvider).goNamed(RouteNames.reachOut);
  return true;
}

/// A backup file with its password, checked (F-013 AC3).
class OpenedBackup {
  const new({required this.file, required this.password, required this.info});

  final File file;
  final String password;
  final BackupInfo info;
}

/// "Enter the backup password". Test ids: `dialog-backup-password`,
/// `field-restore-password`, `btn-restore-open`, `btn-restore-cancel`.
class _BackupPasswordDialog extends ConsumerStatefulWidget {
  const new({required this.file});

  final File file;

  @override
  ConsumerState<_BackupPasswordDialog> createState() =>
      _BackupPasswordDialogState();
}

class _BackupPasswordDialogState extends ConsumerState<_BackupPasswordDialog> {
  final _password = TextEditingController();
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final password = _password.text;
    setState(() => _busy = true);
    try {
      final info = await ref
          .read(backupServiceProvider)
          .inspect(widget.file, password);
      navigator.pop(
        OpenedBackup(file: widget.file, password: password, info: info),
      );
    } on BackupException catch (e) {
      setState(() {
        _busy = false;
        _error = switch (e.problem) {
          BackupProblem.unreadable => l10n.backup_wrongPassword,
          BackupProblem.tooNew => l10n.backup_tooNew,
        };
      });
    } on Object catch (e) {
      AppLogger.error('backup: opening failed', error: e);
      setState(() {
        _busy = false;
        _error = l10n.backup_wrongPassword;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TestId(
      'dialog-backup-password',
      child: AlertDialog(
        title: Text(l10n.backup_enterPasswordTitle),
        content: AppPasswordField(
          testId: 'field-restore-password',
          label: l10n.backup_password,
          errorText: _error,
          showLabel: l10n.backup_showPassword,
          hideLabel: l10n.backup_hidePassword,
          controller: _password,
          autofocus: true,
          onSubmitted: (_) => _open(),
        ),
        actions: [
          AppButton(
            testId: 'btn-restore-cancel',
            label: l10n.backup_cancel,
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.of(context).pop(),
          ),
          AppButton(
            testId: 'btn-restore-open',
            label: l10n.backup_open,
            isLoading: _busy,
            onPressed: _open,
          ),
        ],
      ),
    );
  }
}

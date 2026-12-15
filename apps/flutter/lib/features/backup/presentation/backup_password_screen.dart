import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/features/backup/data/backup_providers.dart';
import 'package:kinlines/features/backup/domain/backup_rules.dart';
import 'package:material_ui/material_ui.dart';

enum _Destination { save, share }

/// Back up now (F-013 AC1): choose a password, create the backup, then save
/// or share it. Pops `true` once it was saved or shared.
/// Test ids: `screen-backup-password`, `field-backup-password`,
/// `field-backup-password-repeat`, `btn-create-backup`; sheet
/// `sheet-backup-ready` with `btn-backup-save`, `btn-backup-share`.
class BackupPasswordScreen extends ConsumerStatefulWidget {
  const new({super.key});

  static Future<bool> show(BuildContext context) async =>
      await Navigator.of(context, rootNavigator: true).push<bool>(
        MaterialPageRoute(builder: (_) => const BackupPasswordScreen()),
      ) ??
      false;

  @override
  ConsumerState<BackupPasswordScreen> createState() =>
      _BackupPasswordScreenState();
}

class _BackupPasswordScreenState extends ConsumerState<BackupPasswordScreen> {
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  PasswordProblem? _problem;
  var _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final problem = checkBackupPassword(_password.text, _repeat.text);
    setState(() => _problem = problem);
    if (problem != null) return;

    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final service = ref.read(backupServiceProvider);
    final files = ref.read(backupFilesProvider);
    setState(() => _busy = true);
    final File file;
    try {
      file = await service.create(_password.text);
    } on Object catch (e) {
      AppLogger.error('backup: creating failed', error: e);
      if (mounted) setState(() => _busy = false);
      messenger.showSnackBar(appSnackBar(message: l10n.backup_createFailed));
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);

    final name = file.uri.pathSegments.last;
    while (true) {
      if (!mounted) return;
      final choice = await showModalBottomSheet<_Destination>(
        context: context,
        builder: (_) => const _ReadySheet(),
      );
      switch (choice) {
        case null:
          await service.discard(file);
          return;
        case _Destination.save:
          if (await files.saveAs(file, name)) {
            await service.recordBackup(file);
            navigator.pop(true);
            return;
          }
        case _Destination.share:
          await files.share(file, name);
          await service.recordBackup(file);
          navigator.pop(true);
          return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.tokens.colors;
    return TestId(
      'screen-backup-password',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.backup_passwordTitle)),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppPasswordField(
                  testId: 'field-backup-password',
                  label: l10n.backup_password,
                  helperText: l10n.backup_passwordHelp,
                  errorText: _problem == PasswordProblem.tooShort
                      ? l10n.backup_passwordTooShort
                      : null,
                  showLabel: l10n.backup_showPassword,
                  hideLabel: l10n.backup_hidePassword,
                  controller: _password,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.md),
                AppPasswordField(
                  testId: 'field-backup-password-repeat',
                  label: l10n.backup_passwordRepeat,
                  errorText: _problem == PasswordProblem.mismatch
                      ? l10n.backup_passwordMismatch
                      : null,
                  showLabel: l10n.backup_showPassword,
                  hideLabel: l10n.backup_hidePassword,
                  controller: _repeat,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _create(),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, color: c.onSurfaceMuted),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(l10n.backup_passwordWarning)),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  testId: 'btn-create-backup',
                  label: l10n.backup_create,
                  icon: Icons.lock_outline_rounded,
                  expand: true,
                  isLoading: _busy,
                  onPressed: _create,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadySheet extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TestId(
      'sheet-backup-ready',
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.backup_readyTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(l10n.backup_readyHelp),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                testId: 'btn-backup-save',
                label: l10n.backup_saveToDevice,
                icon: Icons.save_alt_rounded,
                expand: true,
                onPressed: () => Navigator.of(context).pop(_Destination.save),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                testId: 'btn-backup-share',
                label: l10n.backup_share,
                icon: Icons.share_outlined,
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: () => Navigator.of(context).pop(_Destination.share),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

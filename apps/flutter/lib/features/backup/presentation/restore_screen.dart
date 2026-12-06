import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/logging/app_logger.dart';
import 'package:circles/features/app_lock/presentation/lock_screen.dart';
import 'package:circles/features/backup/data/backup_providers.dart';
import 'package:circles/features/backup/domain/backup_rules.dart';
import 'package:circles/features/backup/presentation/backup_flows.dart';
import 'package:circles/features/backup/presentation/typed_confirm_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// What's in the backup, then Merge (primary) or, deliberately, Replace
/// (BR-BACKUP-03/04). Pops the [RestoreSummary] when something was restored.
/// Test ids: `screen-restore`, `btn-restore-merge`, `btn-restore-replace`.
class RestoreScreen extends ConsumerStatefulWidget {
  const new({required this.backup, super.key});

  final OpenedBackup backup;

  /// Completes once the screen is fully gone: a snackbar shown while it is
  /// still sliding away appears in both scaffolds (ISSUE-018).
  static Future<RestoreSummary?> show(
    BuildContext context,
    OpenedBackup backup,
  ) async {
    final route = MaterialPageRoute<RestoreSummary>(
      builder: (_) => RestoreScreen(backup: backup),
    );
    await Navigator.of(context, rootNavigator: true).push(route);
    return await route.completed;
  }

  @override
  ConsumerState<RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends ConsumerState<RestoreScreen> {
  var _busy = false;

  Future<void> _run(Future<RestoreSummary> Function() restore) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      navigator.pop(await restore());
    } on Object catch (e) {
      // BR-BACKUP-07: the transaction rolled back; nothing changed.
      AppLogger.error('backup: restore failed', error: e);
      if (mounted) setState(() => _busy = false);
      messenger.showSnackBar(appSnackBar(message: l10n.restore_failed));
    }
  }

  /// BR-BACKUP-05: "Restore your settings too?" — null when dismissed.
  Future<bool?> _askSettings() {
    final l10n = context.l10n;
    return showDialog<bool>(
      context: context,
      builder: (dialog) => TestId(
        'dialog-restore-settings',
        child: AlertDialog(
          title: Text(l10n.restore_settingsTitle),
          content: Text(l10n.restore_settingsBody),
          actions: [
            AppButton(
              testId: 'btn-restore-data-only',
              label: l10n.restore_dataOnly,
              variant: AppButtonVariant.text,
              onPressed: () => Navigator.of(dialog).pop(false),
            ),
            AppButton(
              testId: 'btn-restore-with-settings',
              label: l10n.restore_withSettings,
              variant: AppButtonVariant.text,
              onPressed: () => Navigator.of(dialog).pop(true),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _merge() async {
    final withSettings = await _askSettings();
    if (withSettings == null || !mounted) return;
    final b = widget.backup;
    await _run(
      () => ref
          .read(backupServiceProvider)
          .merge(b.file, b.password, withSettings: withSettings),
    );
  }

  Future<void> _replace() async {
    final l10n = context.l10n;
    final service = ref.read(backupServiceProvider);
    final now = await service.currentCounts();
    if (!mounted) return;
    final confirmed = await TypedConfirmScreen.show(
      context,
      TypedConfirmScreen(
        testId: 'screen-confirm-replace',
        title: l10n.replace_title,
        body: l10n.replace_body(now.people, now.interactions),
        word: l10n.replace_word,
        actionLabel: l10n.replace_action,
        onBackUpFirst: (c) => startBackup(c, ref),
      ),
    );
    if (!confirmed || !mounted) return;
    if (!await confirmIdentity(context, ref) || !mounted) return;
    final withSettings = await _askSettings();
    if (withSettings == null || !mounted) return;
    final b = widget.backup;
    await _run(
      () => service.replace(b.file, b.password, withSettings: withSettings),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final info = widget.backup.info;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = DateFormat.yMMMd(locale)
        .add_jm()
        .format(info.createdAt.toLocal());
    final theme = Theme.of(context);
    return TestId(
      'screen-restore',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.restore_title)),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.restore_from(date),
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.restore_counts(
                    info.count('people'),
                    info.count('interactions'),
                    info.count('follow_ups'),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(l10n.restore_mergeHelp),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  testId: 'btn-restore-merge',
                  label: l10n.restore_merge,
                  icon: Icons.merge_rounded,
                  expand: true,
                  isLoading: _busy,
                  onPressed: _merge,
                ),
                // BR-BACKUP-04: far from Merge, low emphasis, error color.
                const SizedBox(height: AppSpacing.xxxl),
                const Divider(),
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: AppButton(
                    testId: 'btn-restore-replace',
                    label: l10n.restore_replace,
                    variant: AppButtonVariant.destructiveText,
                    onPressed: _busy ? null : _replace,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/app/flavor.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/crashes/data/crash_providers.dart';
import 'package:kinlines/features/crashes/domain/crash_rules.dart';
import 'package:kinlines/features/usage/data/usage_providers.dart';
import 'package:kinlines/features/usage/domain/usage_sender.dart';
import 'package:material_ui/material_ui.dart';

/// `YYYY-MM-DD` of a UTC-midnight "today" ([todayProvider]).
String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Settings → Problem reports (F-025). Test ids: `screen-crashes`,
/// `crashes-count`, `btn-crashes-review`, `btn-crashes-delete`; dialog
/// `dialog-crashes-delete` (`btn-crashes-delete-confirm`); the preview is
/// [ReportPreviewSheet] with id `crash`.
class CrashesScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<CrashesScreen> createState() => _CrashesScreenState();
}

class _CrashesScreenState extends ConsumerState<CrashesScreen> {
  @override
  void initState() {
    super.initState();
    // Errors are recorded outside Riverpod: read the file again.
    unawaited(
      Future.microtask(() {
        if (mounted) ref.read(crashEntriesProvider.notifier).refresh();
      }),
    );
  }

  /// BR-CRASH-03: the exact data first; it leaves only on Send.
  Future<void> _review(List<CrashEntry> entries) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final sender = ref.read(usageSenderProvider);
    final reportId = await ref.read(usageRepositoryProvider).reportId();
    final app = ref.read(appVersionProvider).value;
    final os = ref.read(osVersionProvider).value;
    final flavor = ref.read(flavorProvider).name;
    final sent = _day(ref.read(todayProvider));
    if (!mounted) return;
    String data(String comment) => crashReportJson(
      entries: entries,
      reportId: reportId,
      flavor: flavor,
      platform: defaultTargetPlatform.name.toLowerCase(),
      sent: sent,
      app: app,
      os: os,
      comment: comment,
    );
    final ok = await showGuardedSheet<bool>(
      context: context,
      builder: (_) => ReportPreviewSheet(
        id: 'crash',
        texts: ReportPreviewTexts(
          title: l10n.preview_title,
          notes: [l10n.preview_note, l10n.crashes_previewNote],
          showData: l10n.preview_showData,
          notSent: l10n.preview_notSent,
          send: l10n.preview_send,
          sending: l10n.preview_sending,
          cancel: l10n.common_cancel,
          commentLabel: l10n.crashes_comment,
        ),
        data: data,
        commentMaxLength: maxCrashCommentChars,
        send: (body) async =>
            await sender.send(utf8.encode(body), kind: ReportKind.crashes) ==
            UsageSendResult.sent,
      ),
    );
    if (ok != true) return;
    ref.read(crashEntriesProvider.notifier).removeSent(entries);
    messenger.showSnackBar(appSnackBar(message: l10n.crashes_sent));
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => TestId(
        'dialog-crashes-delete',
        child: AlertDialog(
          title: Text(l10n.crashes_deleteTitle),
          actions: [
            AppButton(
              testId: 'btn-crashes-delete-cancel',
              label: l10n.common_cancel,
              variant: AppButtonVariant.text,
              onPressed: () => Navigator.of(dialog).pop(false),
            ),
            AppButton(
              testId: 'btn-crashes-delete-confirm',
              label: l10n.crashes_delete,
              variant: AppButtonVariant.destructive,
              onPressed: () => Navigator.of(dialog).pop(true),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    ref.read(crashEntriesProvider.notifier).clear();
    messenger.showSnackBar(appSnackBar(message: l10n.crashes_deleted));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final entries = ref.watch(crashEntriesProvider);
    // Loaded early so the preview has them.
    ref
      ..watch(appVersionProvider)
      ..watch(osVersionProvider);
    final theme = Theme.of(context);
    return TestId(
      'screen-crashes',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.crashes_title)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Text(l10n.crashes_body),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.crashes_count(entries.length),
                key: const Key('crashes-count'),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                testId: 'btn-crashes-review',
                label: l10n.crashes_review,
                icon: Icons.send_rounded,
                expand: true,
                onPressed: entries.isEmpty ? null : () => _review(entries),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                testId: 'btn-crashes-delete',
                label: l10n.crashes_delete,
                icon: Icons.delete_outline_rounded,
                variant: AppButtonVariant.destructiveText,
                expand: true,
                onPressed: entries.isEmpty ? null : _delete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

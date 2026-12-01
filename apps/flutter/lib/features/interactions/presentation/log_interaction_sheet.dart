import 'dart:async';

import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:circles/features/interactions/domain/interaction.dart';
import 'package:circles/features/interactions/domain/interaction_rules.dart';
import 'package:circles/features/interactions/presentation/interaction_presentation.dart';
import 'package:circles/features/interactions/presentation/interactions_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

enum LogSheetResult { saved, deleted }

/// Bottom sheet to log or edit an interaction (F-005). "Call, now" is
/// 2 taps inside the sheet: pick Call, Save (vision G2).
class LogInteractionSheet extends ConsumerStatefulWidget {
  const new({
    required this.personId,
    this.interaction,
    this.initialMedium,
    super.key,
  });

  final String personId;

  /// `null` to log a new one.
  final Interaction? interaction;

  /// Preselected medium of a new one (F-011 "Log this?" → Edit).
  final Medium? initialMedium;

  static Future<LogSheetResult?> show(
    BuildContext context, {
    required String personId,
    Interaction? interaction,
    Medium? initialMedium,
  }) => showModalBottomSheet<LogSheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    // No swipe-to-close: it skipped "Discard changes?" (phone check).
    enableDrag: false,
    builder: (_) => LogInteractionSheet(
      personId: personId,
      interaction: interaction,
      initialMedium: initialMedium,
    ),
  );

  @override
  ConsumerState<LogInteractionSheet> createState() => _LogSheetState();
}

class _LogSheetState extends ConsumerState<LogInteractionSheet> {
  late final _notes = TextEditingController(text: widget.interaction?.notes);
  late Medium? _medium = widget.interaction?.medium ?? widget.initialMedium;
  late Initiator _who = widget.interaction?.initiatedBy ?? Initiator.unknown;

  /// UTC; null = now.
  late DateTime? _when = widget.interaction?.occurredAt;
  String? _error;

  /// Something would be lost by closing: an edit, or a log offered by
  /// "Log this?" (F-011) that isn't saved yet.
  bool get _dirty {
    final i = widget.interaction;
    return widget.initialMedium != null ||
        _medium != i?.medium ||
        _who != (i?.initiatedBy ?? Initiator.unknown) ||
        _when != i?.occurredAt ||
        _notes.text != (i?.notes ?? '');
  }

  Future<void> _confirmClose() async {
    if (await askDiscardChanges(context) && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickWhen() async {
    final now = ref.read(clockProvider).now();
    final current = (_when ?? now.toUtc()).toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final date = await showDatePicker(
      context: context,
      initialDate: current.isAfter(now) ? today : current,
      firstDate: DateTime(2000),
      lastDate: today, // BR-INT-01: no future
      currentDate: today,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null) return;
    setState(() {
      _when = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ).toUtc();
      _error = null;
    });
  }

  Future<void> _save() async {
    final medium = _medium;
    if (medium == null) return;
    final now = ref.read(clockProvider).now().toUtc();
    final draft = InteractionDraft(
      medium: medium,
      occurredAt: _when ?? now,
      initiatedBy: _who,
      notes: _notes.text,
    );
    final l10n = context.l10n;
    switch (validateInteraction(draft, now: now)) {
      case InteractionValid(:final draft):
        final controller = ref.read(interactionsControllerProvider.notifier);
        if (widget.interaction == null) {
          final created = await controller.create(widget.personId, draft);
          if (mounted) {
            await offerToCompleteFollowUps(
              context,
              ref,
              personId: widget.personId,
              interactionId: created.id,
            );
          }
        } else {
          await controller.update(widget.interaction!.id, draft);
        }
        if (mounted) Navigator.of(context).pop(LogSheetResult.saved);
      case InteractionInvalid(:final error):
        setState(
          () => _error = switch (error) {
            InteractionError.inFuture => l10n.log_errorFuture,
            InteractionError.tooLong => l10n.form_errorTooLong(
              maxInteractionNotesLength,
            ),
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: _notes, // typing changes _dirty
      builder: (context, child) => PopScope(
        canPop: !_dirty,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_confirmClose());
        },
        child: child!,
      ),
      child: Padding(
        padding: sheetInsets(context),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  widget.interaction == null
                      ? l10n.log_title
                      : l10n.log_editTitle,
                  style: text.titleLarge,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.log_how, style: text.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final m in Medium.values)
                    AppFilterChip(
                      testId: 'medium-${m.name}',
                      label: context.mediumLabel(m),
                      icon: m.icon,
                      selected: m == _medium,
                      onTap: () => setState(() => _medium = m),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TestId(
                'log-when',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule_rounded),
                  title: Text(l10n.log_when),
                  subtitle: Text(
                    _when == null ? l10n.log_now : context.whenText(_when!),
                  ),
                  trailing: const Icon(Icons.edit_calendar_outlined),
                  onTap: _pickWhen,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(l10n.who_title, style: text.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final (who, label) in [
                    (Initiator.me, l10n.who_me),
                    (Initiator.them, l10n.who_them),
                    (Initiator.unknown, l10n.who_unknown),
                  ])
                    AppFilterChip(
                      testId: 'who-${who.name}',
                      label: label,
                      selected: who == _who,
                      onTap: () => setState(() => _who = who),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                testId: 'field-interaction-notes',
                label: l10n.log_notes,
                controller: _notes,
                multiline: true,
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: text.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                testId: 'btn-save-interaction',
                label: l10n.common_save,
                expand: true,
                onPressed: _medium == null ? null : _save,
              ),
              if (widget.interaction != null) ...[
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  testId: 'btn-delete-interaction',
                  label: l10n.common_delete,
                  variant: AppButtonVariant.text,
                  expand: true,
                  onPressed: () =>
                      Navigator.of(context).pop(LogSheetResult.deleted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// BR-REM-04: after logging, offer to complete the person's follow-ups that
/// are due today or earlier. Shared by the log sheet and "Log this?" (F-011).
Future<void> offerToCompleteFollowUps(
  BuildContext context,
  WidgetRef ref, {
  required String personId,
  required String interactionId,
}) async {
  final followUps = ref.read(followUpsControllerProvider.notifier);
  final due = await followUps.dueOnContact(personId);
  if (due.isEmpty || !context.mounted) return;
  final l10n = context.l10n;
  final yes = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(l10n.followUp_completeTitle(due.length)),
      actions: [
        AppButton(
          testId: 'btn-complete-no',
          label: l10n.followUp_completeNo,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(dialog).pop(false),
        ),
        AppButton(
          testId: 'btn-complete-yes',
          label: l10n.followUp_completeYes,
          onPressed: () => Navigator.of(dialog).pop(true),
        ),
      ],
    ),
  );
  if (yes ?? false) await followUps.completeOnContact(due, interactionId);
}

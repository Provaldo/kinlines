import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/platform/backup_files.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/features/app_lock/presentation/lock_screen.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/presentation/circle_presentation.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/dates/presentation/date_presentation.dart';
import 'package:kinlines/features/export/data/export_providers.dart';
import 'package:kinlines/features/export/domain/export_rules.dart';
import 'package:kinlines/features/facts/presentation/fact_presentation.dart';
import 'package:kinlines/features/interactions/presentation/interaction_presentation.dart';
import 'package:material_ui/material_ui.dart';

/// F-023 AC1: unlock first when the lock is on (BR-LOCK-06), then Export.
Future<void> startExport(BuildContext context, WidgetRef ref) async {
  if (!await confirmIdentity(context, ref) || !context.mounted) return;
  await Navigator.of(
    context,
    rootNavigator: true,
  ).push<void>(MaterialPageRoute(builder: (_) => const ExportScreen()));
}

/// The files' texts in the app language (BR-EXPORT-02/03).
ExportTexts exportTextsOf(BuildContext context) {
  final l10n = context.l10n;
  return ExportTexts(
    circleName: context.circleName,
    eventTitle: (date, name) => switch (date.kind) {
      DateKind.birthday => l10n.export_eventBirthday(name),
      DateKind.nameDay => l10n.export_eventNameDay(name),
      _ => l10n.export_eventOther(name, context.dateTitle(date)),
    },
    notesHeader: [
      l10n.export_colPerson,
      l10n.export_colCircle,
      l10n.export_colType,
      l10n.export_colTitle,
      l10n.export_colText,
    ],
    notesType: l10n.export_colNotes,
    factType: (type) => type.label(context),
    interactionsHeader: [
      l10n.export_colDate,
      l10n.export_colPerson,
      l10n.export_colCircle,
      l10n.export_colHow,
      l10n.export_colWho,
      l10n.export_colNotes,
    ],
    medium: context.mediumLabel,
    initiator: (who) => context.initiatorText(who) ?? '',
  );
}

/// Test id of a kind's checkbox: `export-kind-<id>`.
String exportKindId(ExportKind kind) => switch (kind) {
  ExportKind.birthdays => 'birthdays',
  ExportKind.nameDays => 'name-days',
  ExportKind.otherDates => 'dates',
  ExportKind.contacts => 'contacts',
  ExportKind.notes => 'notes',
  ExportKind.interactions => 'interactions',
};

/// Settings → Backup & data → Export (F-023). Test ids: `screen-export`,
/// `export-kind-<kind>`, `export-notes-sensitive`, `export-circle-all`,
/// `export-circle-<id>`, `btn-export`; sheet `sheet-export-ready` with
/// `btn-export-save`, `btn-export-share`, `btn-export-cancel`.
class ExportScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> {
  final _kinds = <ExportKind>{};
  Set<String>? _circles;
  var _sensitive = false;
  var _busy = false;

  ExportChoice get _choice => ExportChoice(
    kinds: {..._kinds},
    circleIds: _circles,
    includeSensitive: _sensitive,
  );

  Future<void> _export(ExportData data) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final service = ref.read(exportServiceProvider);
    final files = ref.read(backupFilesProvider);
    setState(() => _busy = true);
    final List<SharedFile> made;
    try {
      made = await service.create(data, _choice, exportTextsOf(context));
    } on Object catch (e) {
      AppLogger.error('export: creating the files failed', error: e);
      if (mounted) setState(() => _busy = false);
      messenger.showSnackBar(appSnackBar(message: l10n.export_failed));
      return;
    }
    if (!mounted) return service.discard(made);
    setState(() => _busy = false);

    try {
      while (true) {
        if (!mounted) return;
        final choice = await FileReadySheet.show(
          context,
          FileReadySheet(
            id: 'export',
            title: l10n.export_readyTitle,
            help: l10n.export_readyHelp,
            saveLabel: l10n.backup_saveToDevice,
            shareLabel: l10n.backup_share,
            cancelLabel: l10n.backup_cancel,
          ),
        );
        switch (choice) {
          case null:
            return;
          case FileDestination.save:
            // One system "save" screen per file (owner: no .zip).
            var saved = false;
            for (final f in made) {
              if (await files.saveAs(f.file, f.name)) saved = true;
            }
            if (!saved) continue;
          case FileDestination.share:
            await files.shareAll(made);
        }
        navigator.pop();
        messenger.showSnackBar(appSnackBar(message: l10n.export_done));
        return;
      }
    } finally {
      // BR-EXPORT-04: no copy is left behind.
      service.discard(made);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final data = ref.watch(exportDataProvider);
    return TestId(
      'screen-export',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.export_title)),
        body: switch (data) {
          AsyncData(:final value) => _form(context, value),
          AsyncError() => Center(child: Text(l10n.export_failed)),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _form(BuildContext context, ExportData data) {
    final l10n = context.l10n;
    final c = context.tokens.colors;
    final counts = exportCounts(data, _circles, includeSensitive: _sensitive);
    final circles = [...data.circles]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    // Turned-off circles at the end (F-023 UX).
    final ordered = [
      ...circles.where((c) => !c.isOff),
      ...circles.where((c) => c.isOff),
    ];

    String label(ExportKind k) => switch (k) {
      ExportKind.birthdays => l10n.export_kindBirthdays,
      ExportKind.nameDays => l10n.export_kindNameDays,
      ExportKind.otherDates => l10n.export_kindOtherDates,
      ExportKind.contacts => l10n.export_kindContacts,
      ExportKind.notes => l10n.export_kindNotes,
      ExportKind.interactions => l10n.export_kindInteractions,
    };
    String count(ExportKind k) {
      final n = counts[k] ?? 0;
      return switch (k) {
        ExportKind.birthdays => l10n.export_countBirthdays(n),
        ExportKind.nameDays => l10n.export_countNameDays(n),
        ExportKind.otherDates => l10n.export_countDates(n),
        ExportKind.contacts => l10n.export_countPeople(n),
        ExportKind.notes => l10n.export_countNotes(n),
        ExportKind.interactions => l10n.export_countInteractions(n),
      };
    }

    String circleLabel(Circle circle) {
      final name = context.circleName(circle);
      return circle.isOff ? l10n.export_circleOff(name) : name;
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          SectionHeader(l10n.export_what),
          for (final k in ExportKind.values) ...[
            TestId(
              'export-kind-${exportKindId(k)}',
              child: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(label(k)),
                subtitle: Text(count(k)),
                value: _kinds.contains(k),
                onChanged: (v) => setState(
                  () => v ?? false ? _kinds.add(k) : _kinds.remove(k),
                ),
              ),
            ),
            if (k == ExportKind.notes && _kinds.contains(k))
              Padding(
                padding: const EdgeInsetsDirectional.only(start: AppSpacing.lg),
                child: TestId(
                  'export-notes-sensitive',
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.export_includeSensitive),
                    value: _sensitive,
                    onChanged: (v) => setState(() => _sensitive = v),
                  ),
                ),
              ),
          ],
          const SizedBox(height: AppSpacing.md),
          SectionHeader(l10n.export_circles),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppFilterChip(
                testId: 'export-circle-all',
                label: l10n.export_allCircles,
                selected: _circles == null,
                onTap: () => setState(() => _circles = null),
              ),
              for (final circle in ordered)
                CircleChip(
                  testId: 'export-circle-${circle.id}',
                  label: circleLabel(circle),
                  hue: accentOf(circle.color),
                  selected: _circles?.contains(circle.id) ?? false,
                  onTap: () => setState(
                    () => _circles = toggleCircle(_circles, circle.id),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_open_rounded, color: c.onSurfaceMuted),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.export_notEncrypted,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: c.onSurfaceMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            testId: 'btn-export',
            label: l10n.export_action,
            icon: Icons.ios_share_rounded,
            expand: true,
            isLoading: _busy,
            onPressed: canExport(counts, _kinds) ? () => _export(data) : null,
          ),
        ],
      ),
    );
  }
}

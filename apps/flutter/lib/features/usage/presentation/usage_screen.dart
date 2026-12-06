import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/platform/platform_providers.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/usage/data/usage_providers.dart';
import 'package:circles/features/usage/domain/usage.dart';
import 'package:circles/features/usage/domain/usage_report.dart';
import 'package:circles/features/usage/domain/usage_rules.dart';
import 'package:circles/features/usage/presentation/usage_controller.dart';
import 'package:circles/features/usage/presentation/usage_presentation.dart';
import 'package:circles/features/usage/presentation/usage_summary.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// How many features Most used shows.
const _topFeatures = 5;

/// How many settings Settings changed shows.
const _topSettings = 3;

/// Settings → Your usage and feedback (F-017). Test id: `screen-usage`.
/// The feedback answers live only here: forgotten after sharing or leaving.
class UsageScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<UsageScreen> createState() => _UsageScreenState();
}

class _UsageScreenState extends ConsumerState<UsageScreen> {
  final _feedback = <FeedbackPart, FeedbackRating>{};
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  /// BR-USAGE-03: the exact text first; it leaves only on Share.
  Future<void> _previewAndShare(
    UsageState state,
    String? version,
    UsageSizes sizes,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final today = ref.read(todayProvider);
    final summary = usageSummaryText(
      context,
      state: state,
      today: today,
      version: version,
      sizes: sizes,
      feedback: _feedback,
      comment: _comment.text,
    );
    final reportId = await ref.read(usageRepositoryProvider).reportId();
    if (!mounted) return;
    // What is sent: the JSON (docs/engineering/usage-report-format.md).
    final body = usageReportBody(
      usageReport(
        state: state,
        today: today,
        reportId: reportId,
        appVersion: version,
        platform: defaultTargetPlatform.name.toLowerCase(),
        language: Localizations.localeOf(context).languageCode,
        sizes: sizes,
        feedback: _feedback,
        comment: _comment.text,
      ),
    );
    final how = await showGuardedSheet<_SendBy>(
      context: context,
      builder: (_) => _PreviewSheet(summary: summary, data: body),
    );
    if (how == null) return;
    final emailed =
        how == _SendBy.email &&
        await ref
            .read(launcherProvider)
            .open(usageEmailUri(subject: usageReportSubject, body: body));
    // No email app (or "Share another way"): the share sheet.
    if (!emailed) await ref.read(sharerProvider).shareText(body);
    // Shared: no more invitation (BR-USAGE-06); the answers are forgotten.
    await ref.read(usageControllerProvider.notifier).inviteNever();
    if (!mounted) return;
    setState(() {
      _feedback.clear();
      _comment.clear();
    });
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(appSnackBar(message: l10n.preview_thanks));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(usageStateProvider).value ?? const UsageState();
    final today = ref.watch(todayProvider);
    final controller = ref.read(usageControllerProvider.notifier);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final since = state.since;
    final version = ref.watch(appVersionProvider).value;
    // Watched here so the numbers are loaded when the preview opens.
    final sizes = ref.watch(usageSizesProvider);
    final counts = state.counts;
    final muted = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

    Widget header(String title, String id) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        0,
      ),
      child: SectionHeader(title, key: Key(id)),
    );

    Widget item(UsageKey key, int count) => TestId(
      'usage-item-${key.key}',
      child: ListTile(
        title: Text(context.usageLabel(key)),
        trailing: Text(l10n.usage_times(count)),
      ),
    );

    final features = mostUsed(counts, UsageGroup.feature);
    final settings = mostUsed(counts, UsageGroup.setting);
    final tabs = mostUsed(counts, UsageGroup.tab);
    final never = neverUsed(counts);

    return TestId(
      'screen-usage',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.usage_title)),
        body: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(l10n.usage_intro, style: muted),
            ),
            Padding(
              key: const Key('usage-counts-only'),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Text(l10n.usage_countsOnly, style: muted),
            ),
            if (version != null)
              Padding(
                key: const Key('usage-app-version'),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Text(l10n.usage_appVersion(version), style: muted),
              ),
            TestId(
              'switch-usage',
              child: SwitchListTile(
                title: Text(l10n.usage_switch),
                subtitle: Text(
                  !state.enabled
                      ? l10n.usage_offNote
                      : since == null
                      ? l10n.usage_empty
                      : l10n.usage_since(
                          DateFormat.yMMMd(locale).format(since),
                        ),
                ),
                value: state.enabled,
                onChanged: (on) => controller.setEnabled(enabled: on),
              ),
            ),
            if (since != null) ...[
              header(l10n.usage_days, 'section-usage-days'),
              for (final w in weeksUsed(counts, since: since, today: today))
                TestId(
                  'usage-week-${w.number}',
                  child: ListTile(
                    title: Text(l10n.usage_week(w.number)),
                    trailing: Text(l10n.usage_weekDays(w.daysUsed, w.days)),
                  ),
                ),
            ],
            if (tabs.isNotEmpty) ...[
              header(l10n.usage_tabs, 'section-usage-tabs'),
              for (final (key, count) in tabs) item(key, count),
            ],
            if (features.isNotEmpty) ...[
              header(l10n.usage_features, 'section-usage-features'),
              for (final (key, count) in features.take(_topFeatures))
                item(key, count),
            ],
            if (settings.isNotEmpty) ...[
              header(l10n.usage_settingsChanged, 'section-usage-settings'),
              for (final (key, count) in settings.take(_topSettings))
                item(key, count),
            ],
            if (since != null && never.isNotEmpty) ...[
              header(l10n.usage_never, 'section-usage-never'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Text(
                  key: const Key('usage-never'),
                  [for (final k in never) context.usageLabel(k)].join(', '),
                ),
              ),
            ],
            header(l10n.feedback_title, 'section-feedback'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Text(l10n.feedback_intro, style: muted),
            ),
            for (final part in FeedbackPart.values)
              _FeedbackRow(
                part: part,
                rating: _feedback[part],
                onChanged: (rating) => setState(() {
                  if (rating == null) {
                    _feedback.remove(part);
                  } else {
                    _feedback[part] = rating;
                  }
                }),
              ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: AppTextField(
                testId: 'field-feedback-comment',
                label: l10n.feedback_comment,
                helperText: l10n.feedback_commentHint,
                controller: _comment,
                multiline: true,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: AppButton(
                testId: 'btn-usage-preview',
                label: l10n.usage_preview,
                icon: Icons.ios_share_rounded,
                expand: true,
                onPressed: () => _previewAndShare(state, version, sizes),
              ),
            ),
            if (since != null)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: AppButton(
                  testId: 'btn-usage-reset',
                  label: l10n.usage_reset,
                  variant: AppButtonVariant.text,
                  onPressed: () async {
                    if (await _confirmReset()) await controller.reset();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<bool> _confirmReset() async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.usage_resetTitle),
        content: Text(l10n.usage_resetBody),
        actions: [
          AppButton(
            testId: 'btn-usage-reset-cancel',
            label: l10n.common_cancel,
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.of(dialog).pop(false),
          ),
          AppButton(
            testId: 'btn-usage-reset-confirm',
            label: l10n.usage_reset,
            onPressed: () => Navigator.of(dialog).pop(true),
          ),
        ],
      ),
    );
    return ok ?? false;
  }
}

/// One part of the app with its four answers; tapping the chosen one again
/// clears it.
class _FeedbackRow extends StatelessWidget {
  const new({
    required this.part,
    required this.rating,
    required this.onChanged,
  });

  final FeedbackPart part;
  final FeedbackRating? rating;
  final ValueChanged<FeedbackRating?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = context.feedbackPartLabel(part);
    return Padding(
      key: Key('feedback-${part.name}'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final r in FeedbackRating.values)
                AppFilterChip(
                  testId: 'feedback-${part.name}-${r.name}',
                  label: context.feedbackRatingLabel(r),
                  semanticLabel: l10n.feedbackRating_semantics(
                    name,
                    context.feedbackRatingLabel(r),
                  ),
                  selected: rating == r,
                  onTap: () => onChanged(rating == r ? null : r),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// How the user chose to send the summary.
enum _SendBy { email, share }

/// BR-USAGE-03: a readable summary, the exact data that is sent, then Send
/// by email (to [developerEmail]) / Share another way / Cancel.
class _PreviewSheet extends StatelessWidget {
  const new({required this.summary, required this.data});

  /// In the app's language, for the user.
  final String summary;

  /// Exactly what is sent.
  final String data;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return TestId(
      'sheet-usage-preview',
      child: SingleChildScrollView(
        padding: sheetInsets(context) + const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.preview_title,
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.preview_note, style: muted),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.usage_countsOnly, style: muted),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.preview_emailNote(developerEmail), style: muted),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              testId: 'usage-preview-text',
              child: SelectableText(summary),
            ),
            const SizedBox(height: AppSpacing.sm),
            TestId(
              'usage-preview-data',
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(l10n.preview_showData),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SelectableText(
                      data,
                      key: const Key('usage-preview-json'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              testId: 'btn-usage-email',
              label: l10n.preview_email,
              icon: Icons.email_outlined,
              expand: true,
              onPressed: () => Navigator.of(context).pop(_SendBy.email),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              testId: 'btn-usage-share',
              label: l10n.preview_shareOther,
              icon: Icons.ios_share_rounded,
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: () => Navigator.of(context).pop(_SendBy.share),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              testId: 'btn-usage-share-cancel',
              label: l10n.common_cancel,
              variant: AppButtonVariant.text,
              expand: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

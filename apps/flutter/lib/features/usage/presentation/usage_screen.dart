import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/usage/data/usage_providers.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/domain/usage_report.dart';
import 'package:kinlines/features/usage/domain/usage_rules.dart';
import 'package:kinlines/features/usage/domain/usage_sender.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:kinlines/features/usage/presentation/usage_presentation.dart';
import 'package:kinlines/features/usage/presentation/usage_summary.dart';
import 'package:material_ui/material_ui.dart';

/// How many features Most used shows.
const _topFeatures = 5;

/// How many settings Settings changed shows.
const _topSettings = 3;

/// Settings → Your usage and feedback (F-017). Test id: `screen-usage`.
/// The feedback answers live only here: forgotten after sending or leaving.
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

  /// BR-USAGE-03, F-017 change 7: the exact data first; it leaves only on
  /// Send, as one signed request to the usage server (ADR-0024).
  Future<void> _previewAndSend(
    UsageState state,
    String? version,
    UsageSizes sizes,
  ) async {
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
    final data = usageReportJson(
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
    final sender = ref.read(usageSenderProvider);
    final sent = await showGuardedSheet<bool>(
      context: context,
      builder: (_) => _PreviewSheet(
        summary: summary,
        data: data,
        send: () async =>
            await sender.send(utf8.encode(data)) == UsageSendResult.sent,
      ),
    );
    if (sent != true) return;
    // Sent: no more invitation (BR-USAGE-06); the answers are forgotten.
    await ref.read(usageControllerProvider.notifier).inviteNever();
    if (!mounted) return;
    setState(() {
      _feedback.clear();
      _comment.clear();
    });
    await _thank();
  }

  /// F-017 change 3: the thanks stay until Close, so they're seen.
  Future<void> _thank() => showDialog<void>(
    context: context,
    builder: (dialog) {
      final l10n = dialog.l10n;
      return TestId(
        'dialog-usage-thanks',
        child: AlertDialog(
          icon: const Icon(Icons.favorite_rounded),
          title: Text(l10n.thanks_title),
          content: Text(l10n.thanks_body),
          actions: [
            AppButton(
              testId: 'btn-usage-thanks-close',
              label: l10n.common_close,
              onPressed: () => Navigator.of(dialog).pop(),
            ),
          ],
        ),
      );
    },
  );

  /// F-017 change 3: every part answered (BR-USAGE-03), then the preview.
  Future<void> _feedbackThenSend(
    UsageState state,
    String? version,
    UsageSizes sizes,
  ) async {
    final next = await showGuardedSheet<bool>(
      context: context,
      builder: (_) => _FeedbackSheet(feedback: _feedback, comment: _comment),
    );
    if (mounted) setState(() {}); // the answers so far stay on this page
    if (next != true || !mounted) return;
    await _previewAndSend(state, version, sizes);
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

    // F-017 change 3: big sections start closed, with a one-line summary,
    // so the whole page reads at a glance.
    Widget section({
      required String id,
      required String title,
      required String summary,
      required List<Widget> children,
    }) => TestId(
      id,
      child: ExpansionTile(
        title: Text(title),
        subtitle: Text(summary, style: muted),
        children: children,
      ),
    );
    String top(List<(UsageKey, int)> list) =>
        l10n.usage_mostOften(context.usageLabel(list.first.$1));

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
    final weeks = since == null
        ? const <WeekUse>[]
        : weeksUsed(counts, since: since, today: today);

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
            if (weeks.isNotEmpty)
              section(
                id: 'section-usage-days',
                title: l10n.usage_days,
                summary: [
                  l10n.usage_week(weeks.last.number),
                  l10n.usage_weekDays(weeks.last.daysUsed, weeks.last.days),
                ].join(' · '),
                children: [
                  for (final w in weeks)
                    TestId(
                      'usage-week-${w.number}',
                      child: ListTile(
                        title: Text(l10n.usage_week(w.number)),
                        trailing: Text(l10n.usage_weekDays(w.daysUsed, w.days)),
                      ),
                    ),
                ],
              ),
            if (tabs.isNotEmpty)
              section(
                id: 'section-usage-tabs',
                title: l10n.usage_tabs,
                summary: top(tabs),
                children: [for (final (key, count) in tabs) item(key, count)],
              ),
            if (features.isNotEmpty)
              section(
                id: 'section-usage-features',
                title: l10n.usage_features,
                summary: top(features),
                children: [
                  for (final (key, count) in features.take(_topFeatures))
                    item(key, count),
                ],
              ),
            if (settings.isNotEmpty)
              section(
                id: 'section-usage-settings',
                title: l10n.usage_settingsChanged,
                summary: top(settings),
                children: [
                  for (final (key, count) in settings.take(_topSettings))
                    item(key, count),
                ],
              ),
            header(l10n.feedback_title, 'section-feedback'),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(l10n.feedback_pageIntro, style: muted),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: AppButton(
                testId: 'btn-usage-feedback',
                label: l10n.feedback_send,
                icon: Icons.rate_review_outlined,
                expand: true,
                onPressed: () => _feedbackThenSend(state, version, sizes),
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

/// F-017 change 4: one part of the app, required (`*`), that opens to its
/// four answers. Answered: it closes, shows the answer and a green tick.
/// Unanswered after Preview was tried: an amber "!". Tapping the chosen
/// answer again clears it.
class _FeedbackPartTile extends StatelessWidget {
  const new({
    required this.part,
    required this.rating,
    required this.open,
    required this.missing,
    required this.onToggle,
    required this.onChanged,
  });

  final FeedbackPart part;
  final FeedbackRating? rating;
  final bool open;

  /// Preview was tried and this part has no answer yet.
  final bool missing;
  final VoidCallback onToggle;
  final ValueChanged<FeedbackRating?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = context.tokens.status;
    final name = context.feedbackPartLabel(part);
    final answer = rating == null ? null : context.feedbackRatingLabel(rating!);
    // Change 5: opening and closing slide; none when animations are off.
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppDurations.medium;
    final (IconData? icon, Color? color, String state) = switch ((
      answer,
      missing,
    )) {
      (final a?, _) => (
        Icons.check_circle_rounded,
        status.onTrack,
        l10n.feedback_answered(a),
      ),
      (null, true) => (
        Icons.error_rounded,
        status.dueSoon,
        l10n.feedback_missing,
      ),
      (null, false) => (null, null, l10n.feedback_notAnswered),
    };
    return Column(
      key: Key('feedback-${part.name}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: open,
          label: '${l10n.feedback_requiredPart(name)}, $state',
          excludeSemantics: true,
          child: InkWell(
            key: Key('feedback-${part.name}-header'),
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.touchTarget,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.feedback_requiredTitle(name),
                          style: theme.textTheme.titleSmall,
                        ),
                        if (!open && answer != null)
                          Text(
                            answer,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: motion,
                    child: icon == null
                        ? const SizedBox.shrink()
                        : Padding(
                            key: ValueKey(icon),
                            padding: const EdgeInsetsDirectional.only(
                              end: AppSpacing.sm,
                            ),
                            child: Icon(
                              icon,
                              key: Key(
                                'feedback-${part.name}-'
                                '${answer != null ? 'done' : 'missing'}',
                              ),
                              color: color,
                            ),
                          ),
                  ),
                  AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: motion,
                    curve: Curves.easeInOut,
                    child: const Icon(Icons.expand_more_rounded),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: motion,
          curve: Curves.easeInOut,
          alignment: AlignmentDirectional.topStart,
          child: !open
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Wrap(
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
                ),
        ),
        const Divider(height: 1),
      ],
    );
  }
}

/// F-017 changes 3–4: every part is required (`*`); answering one closes it
/// with a tick. Preview is always enabled: with parts unanswered it says so
/// and marks them with "!" (nothing scrolls). The comment is
/// folded away. The answers live in the page's [feedback] / [comment], so
/// closing the sheet keeps them.
class _FeedbackSheet extends StatefulWidget {
  const new({required this.feedback, required this.comment});

  final Map<FeedbackPart, FeedbackRating> feedback;
  final TextEditingController comment;

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  /// Unanswered parts start open; answered ones closed.
  late final Set<FeedbackPart> _open = {
    for (final p in FeedbackPart.values)
      if (!widget.feedback.containsKey(p)) p,
  };
  var _triedPreview = false;

  List<FeedbackPart> get _missing => [
    for (final p in FeedbackPart.values)
      if (!widget.feedback.containsKey(p)) p,
  ];

  void _answer(FeedbackPart part, FeedbackRating? rating) => setState(() {
    if (rating == null) {
      widget.feedback.remove(part);
    } else {
      widget.feedback[part] = rating;
      _open.remove(part);
    }
  });

  void _preview() {
    final missing = _missing;
    if (missing.isEmpty) {
      Navigator.of(context).pop(true);
      return;
    }
    // Change 5: only the warning and the "!" marks; nothing moves, so the
    // warning can be read where the user is.
    setState(() => _triedPreview = true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final missing = _triedPreview ? _missing : const <FeedbackPart>[];
    return TestId(
      'sheet-feedback',
      child: SingleChildScrollView(
        padding: sheetInsets(context) + const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.feedback_title,
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.feedback_intro, style: muted),
            const SizedBox(height: AppSpacing.sm),
            const Divider(height: 1),
            for (final part in FeedbackPart.values)
              _FeedbackPartTile(
                part: part,
                rating: widget.feedback[part],
                open: _open.contains(part),
                missing: missing.contains(part),
                onToggle: () => setState(() {
                  if (!_open.remove(part)) _open.add(part);
                }),
                onChanged: (rating) => _answer(part, rating),
              ),
            const SizedBox(height: AppSpacing.md),
            TestId(
              'feedback-comment-toggle',
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                initiallyExpanded: widget.comment.text.trim().isNotEmpty,
                title: Text(l10n.feedback_comment),
                children: [
                  AppTextField(
                    testId: 'field-feedback-comment',
                    label: l10n.feedback_commentHint,
                    controller: widget.comment,
                    multiline: true,
                    maxLength: usageCommentMaxLength,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (missing.isNotEmpty) ...[
              Semantics(
                liveRegion: true,
                child: Row(
                  key: const Key('feedback-missing'),
                  children: [
                    Icon(
                      Icons.error_rounded,
                      color: context.tokens.status.dueSoon,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.feedback_answerAll,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            AppButton(
              testId: 'btn-feedback-next',
              label: l10n.usage_preview,
              icon: Icons.arrow_forward_rounded,
              expand: true,
              onPressed: _preview,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              testId: 'btn-feedback-cancel',
              label: l10n.common_cancel,
              variant: AppButtonVariant.text,
              expand: true,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }
}

/// BR-USAGE-03, F-017 change 7: a readable summary, the exact data that is
/// sent, then Send / Cancel. Send stays here while sending; it closes the
/// sheet (true) only when the report was stored, else says so and lets the
/// user try again. Nothing is retried by itself.
class _PreviewSheet extends StatefulWidget {
  const new({required this.summary, required this.data, required this.send});

  /// In the app's language, for the user.
  final String summary;

  /// Exactly what is sent.
  final String data;

  /// Sends [data]; true when the server stored it.
  final Future<bool> Function() send;

  @override
  State<_PreviewSheet> createState() => _PreviewSheetState();
}

class _PreviewSheetState extends State<_PreviewSheet> {
  var _sending = false;
  var _failed = false;

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _failed = false;
    });
    final sent = await widget.send();
    if (!mounted) return;
    if (sent) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _sending = false;
      _failed = true;
    });
  }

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
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              testId: 'usage-preview-text',
              child: SelectableText(widget.summary),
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
                      widget.data,
                      key: const Key('usage-preview-json'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (_failed) ...[
              Semantics(
                liveRegion: true,
                child: Row(
                  key: const Key('usage-not-sent'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.preview_notSent,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            AppButton(
              testId: 'btn-usage-send',
              label: l10n.preview_send,
              semanticLabel: _sending ? l10n.preview_sending : null,
              icon: Icons.send_rounded,
              isLoading: _sending,
              expand: true,
              onPressed: _send,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              testId: 'btn-usage-send-cancel',
              label: l10n.common_cancel,
              variant: AppButtonVariant.text,
              expand: true,
              onPressed: _sending ? null : () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/platform/platform_providers.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/usage/domain/usage.dart';
import 'package:circles/features/usage/domain/usage_rules.dart';
import 'package:circles/features/usage/presentation/usage_controller.dart';
import 'package:circles/features/usage/presentation/usage_presentation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// How many features Most used shows.
const _topFeatures = 5;

/// How many settings Settings changed shows.
const _topSettings = 3;

/// Settings → Your usage and feedback (F-017). Test id: `screen-usage`.
class UsageScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(usageStateProvider).value ?? const UsageState();
    final today = ref.watch(todayProvider);
    final controller = ref.read(usageControllerProvider.notifier);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final since = state.since;
    final version = ref.watch(appVersionProvider).value;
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
            if (since != null)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: AppButton(
                  testId: 'btn-usage-reset',
                  label: l10n.usage_reset,
                  variant: AppButtonVariant.text,
                  onPressed: () async {
                    if (await _confirmReset(context)) await controller.reset();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<bool> _confirmReset(BuildContext context) async {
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

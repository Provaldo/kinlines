import 'dart:async';

import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/platform/contacts_source.dart';
import 'package:circles/core/platform/platform_providers.dart';
import 'package:circles/core/utils/text_normalize.dart';
import 'package:circles/features/circles/domain/circle.dart';
import 'package:circles/features/circles/presentation/circle_presentation.dart';
import 'package:circles/features/circles/presentation/circles_controller.dart';
import 'package:circles/features/contacts_import/presentation/contacts_import_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Import from phone contacts (F-010). Test id: `screen-import-contacts`.
///
/// Several people at once into a circle (pops with the number added), or
/// with [pickOne] a single contact for the Add person form (pops with its id).
class ImportContactsScreen extends ConsumerStatefulWidget {
  const new({this.pickOne = false, this.initialCircleId, super.key});

  final bool pickOne;
  final String? initialCircleId;

  @override
  ConsumerState<ImportContactsScreen> createState() =>
      _ImportContactsScreenState();
}

class _ImportContactsScreenState extends ConsumerState<ImportContactsScreen> {
  ContactsAccess? _access;
  final _search = TextEditingController();
  final _picked = <String>{};
  String? _circleId;
  var _importing = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    unawaited(_checkAccess());
    // Back from the system settings: access may have changed (AC2).
    _lifecycle = AppLifecycleListener(onResume: _checkAccess);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _checkAccess() async {
    final access = await ref.read(contactsSourceProvider).access();
    if (!mounted || access == _access) return;
    if (access == ContactsAccess.granted) ref.invalidate(phoneContactsProvider);
    setState(() => _access = access);
  }

  Future<void> _requestAccess() async {
    final access = await ref.read(contactsSourceProvider).requestAccess();
    if (mounted) setState(() => _access = access);
  }

  Future<void> _import(String circleId) async {
    setState(() => _importing = true);
    final count = await ref
        .read(contactsImportControllerProvider.notifier)
        .importContacts(_picked.toList(), circleId);
    if (mounted) context.pop(count);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final circles = [
      for (final c in ref.watch(circlesProvider).value ?? <CircleWithCount>[])
        c.circle,
    ];
    final circle =
        circles
            .where((c) => c.id == (_circleId ?? widget.initialCircleId))
            .firstOrNull ??
        circles.firstOrNull;

    return TestId(
      'screen-import-contacts',
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.pickOne ? l10n.import_pickTitle : l10n.import_title,
          ),
        ),
        body: switch (_access) {
          null => const Center(child: CircularProgressIndicator()),
          ContactsAccess.granted => _ContactList(
            search: _search,
            pickOne: widget.pickOne,
            picked: _picked,
            onToggle: (id) => setState(
              () => _picked.contains(id) ? _picked.remove(id) : _picked.add(id),
            ),
            onSearch: () => setState(() {}),
          ),
          final access => _AccessExplainer(
            access: access,
            onAllow: _requestAccess,
            onOpenSettings: () =>
                ref.read(contactsSourceProvider).openSettings(),
          ),
        },
        bottomNavigationBar: widget.pickOne || _access != ContactsAccess.granted
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.sm,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (circle != null)
                        _CirclePicker(
                          circles: circles,
                          selected: circle,
                          onSelected: (id) => setState(() => _circleId = id),
                        ),
                      AppButton(
                        testId: 'btn-import',
                        label: l10n.import_add(_picked.length),
                        icon: Icons.person_add_alt_1_rounded,
                        isLoading: _importing,
                        onPressed: _picked.isEmpty || circle == null
                            ? null
                            : () => _import(circle.id),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _AccessExplainer extends StatelessWidget {
  const new({
    required this.access,
    required this.onAllow,
    required this.onOpenSettings,
  });

  final ContactsAccess access;
  final VoidCallback onAllow;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final blocked = access == ContactsAccess.blocked;
    return SingleChildScrollView(
      child: EmptyState(
        testId: blocked ? 'empty-contacts-blocked' : 'empty-contacts-explainer',
        icon: blocked ? Icons.no_accounts_outlined : Icons.contacts_outlined,
        title: blocked ? l10n.import_blockedTitle : l10n.import_explainTitle,
        message: blocked ? l10n.import_blockedBody : l10n.import_explainBody,
        action: blocked
            ? AppButton(
                testId: 'btn-open-settings',
                label: l10n.import_openSettings,
                icon: Icons.settings_outlined,
                onPressed: onOpenSettings,
              )
            : AppButton(
                testId: 'btn-allow-contacts',
                label: l10n.import_allow,
                onPressed: onAllow,
              ),
      ),
    );
  }
}

class _ContactList extends ConsumerWidget {
  const new({
    required this.search,
    required this.pickOne,
    required this.picked,
    required this.onToggle,
    required this.onSearch,
  });

  final TextEditingController search;
  final bool pickOne;
  final Set<String> picked;
  final ValueChanged<String> onToggle;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final contacts = ref.watch(_searchableProvider);
    final linked = ref.watch(linkedPhoneContactsProvider).value ?? const {};
    final query = search.text.trim();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: AppTextField(
            testId: 'field-import-search',
            label: l10n.import_search,
            prefixIcon: Icons.search_rounded,
            controller: search,
            textInputAction: TextInputAction.search,
            onChanged: (_) => onSearch(),
          ),
        ),
        Expanded(
          child: switch (contacts) {
            AsyncData(:final value) => () {
              final shown = _filter(value, query);
              if (value.isEmpty) {
                return EmptyState(
                  testId: 'empty-contacts',
                  icon: Icons.contacts_outlined,
                  title: l10n.import_empty,
                );
              }
              if (shown.isEmpty) {
                return EmptyState(
                  testId: 'empty-import-search',
                  icon: Icons.search_off_rounded,
                  title: l10n.import_noResults(query),
                );
              }
              // Lazy: 1,000+ contacts (AC8).
              return ListView.builder(
                itemCount: shown.length,
                itemBuilder: (context, i) {
                  final c = shown[i].contact;
                  final already = linked.contains(c.id);
                  final subtitle = already
                      ? l10n.import_already
                      : c.firstNumber;
                  return TestId(
                    'import-contact-${c.id}',
                    child: pickOne
                        ? ListTile(
                            enabled: !already,
                            leading: const Icon(Icons.person_outline_rounded),
                            title: Text(c.displayName),
                            subtitle: subtitle == null ? null : Text(subtitle),
                            onTap: () => context.pop(c.id),
                          )
                        : CheckboxListTile(
                            enabled: !already,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: already || picked.contains(c.id),
                            title: Text(c.displayName),
                            subtitle: subtitle == null ? null : Text(subtitle),
                            onChanged: (_) => onToggle(c.id),
                          ),
                  );
                },
              );
            }(),
            AsyncError() => Center(child: Text(l10n.common_error)),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ],
    );
  }

  /// Name words start with the query words (like People search), or the
  /// number contains its digits.
  static List<_Searchable> _filter(List<_Searchable> all, String query) {
    if (query.isEmpty) return all;
    final words = normalizeSearch(query).split(' ').where((w) => w.isNotEmpty);
    final digits = query.replaceAll(RegExp('[^0-9]'), '');
    return [
      for (final s in all)
        if (words.every((w) => ' ${s.key}'.contains(' $w')) ||
            (digits.length >= 3 && s.digits.contains(digits)))
          s,
    ];
  }
}

typedef _Searchable = ({
  PhoneContactSummary contact,
  String key,
  String digits,
});

/// Contacts with their search keys, computed once per load.
final FutureProvider<List<_Searchable>> _searchableProvider =
    FutureProvider.autoDispose<List<_Searchable>>((ref) async {
      final contacts = await ref.watch(phoneContactsProvider.future);
      return [
        for (final c in contacts)
          (
            contact: c,
            key: normalizeSearch(c.displayName),
            digits: (c.firstNumber ?? '').replaceAll(RegExp('[^0-9]'), ''),
          ),
      ];
    });

class _CirclePicker extends StatelessWidget {
  const new({
    required this.circles,
    required this.selected,
    required this.onSelected,
  });

  final List<Circle> circles;
  final Circle selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => TestId(
    'import-circle',
    child: PopupMenuButton<String>(
      tooltip: context.l10n.import_circle(context.circleName(selected)),
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final c in circles)
          CheckedPopupMenuItem(
            key: Key('import-circle-${c.id}'),
            value: c.id,
            checked: c.id == selected.id,
            child: Text(context.circleName(c)),
          ),
      ],
      // The spoken name (ISSUE-015: tooltips are visual only).
      child: Semantics(
        label: context.l10n.import_circle(context.circleName(selected)),
        excludeSemantics: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: CircleChip(
                  testId: 'import-circle-chip',
                  label: context.circleName(selected),
                  hue: accentOf(selected.color),
                  selected: true,
                ),
              ),
              const Icon(Icons.arrow_drop_down_rounded),
            ],
          ),
        ),
      ),
    ),
  );
}

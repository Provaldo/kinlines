import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/app_router.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/presentation/circle_presentation.dart';
import 'package:kinlines/features/circles/presentation/circles_controller.dart';
import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_exchange/presentation/receive_controller.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_method_presentation.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/dates/presentation/date_presentation.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_up_sheet.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';
import 'package:material_ui/material_ui.dart';

/// A received card (scan or `.vcf`, F-015 AC6–AC8). Several cards in one
/// file: pick one first. Test id: `screen-received-card`.
class ReceivedCardScreen extends StatefulWidget {
  const new({required this.cards, super.key});

  final List<SharedCard> cards;

  @override
  State<ReceivedCardScreen> createState() => _ReceivedCardScreenState();
}

class _ReceivedCardScreenState extends State<ReceivedCardScreen> {
  late SharedCard? _card = widget.cards.length == 1
      ? widget.cards.single
      : null;

  @override
  Widget build(BuildContext context) {
    final card = _card;
    if (card != null) return _CardForm(card: card);
    final l10n = context.l10n;
    return TestId(
      'screen-received-card',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.received_pickTitle)),
        body: ListView(
          children: [
            for (final (i, c) in widget.cards.indexed)
              TestId(
                'received-pick-$i',
                child: ListTile(
                  leading: const Icon(Icons.person_outline_rounded),
                  title: Text(c.fullName),
                  subtitle: c.methods.isEmpty
                      ? null
                      : Text(c.methods.first.value),
                  onTap: () => setState(() => _card = c),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CardForm extends ConsumerStatefulWidget {
  const new({required this.card});

  final SharedCard card;

  @override
  ConsumerState<_CardForm> createState() => _CardFormState();
}

class _CardFormState extends ConsumerState<_CardForm> {
  final _metWhere = TextEditingController();

  /// Unticked method indexes (everything starts ticked).
  final _unticked = <int>{};
  String? _circleId;
  late DateTime _metOn;
  var _followUp = false;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    final today = ref.read(todayProvider);
    _metOn = today;
    // Flow 5: same event, next person.
    if (ref.read(lastMetWhereProvider) case (:final where, :final day)
        when day == today) {
      _metWhere.text = where;
    }
  }

  @override
  void dispose() {
    _metWhere.dispose();
    super.dispose();
  }

  SharedCard get _picked => widget.card.copyWith(
    methods: [
      for (final (i, m) in widget.card.methods.indexed)
        if (!_unticked.contains(i)) m,
    ],
  );

  Future<void> _pickMetOn() async {
    final now = ref.read(clockProvider).now();
    final picked = await showDatePicker(
      context: context,
      builder: keepTooltipSemantics,
      initialDate: _metOn,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) {
      setState(
        () => _metOn = DateTime.utc(picked.year, picked.month, picked.day),
      );
    }
  }

  Future<void> _add(String circleId) async {
    setState(() => _busy = true);
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final root = ref.read(rootNavigatorKeyProvider);
    final followUp = _followUp;
    final metOn = _metOn;
    ref.read(lastMetWhereProvider.notifier).remember(_metWhere.text, metOn);
    final person = await ref
        .read(receiveControllerProvider.notifier)
        .add(
          _picked,
          circleId: circleId,
          metOn: metOn,
          metWhere: _metWhere.text,
        );
    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        appSnackBar(message: l10n.received_added(displayLabel(person))),
      );
    unawaited(
      router.pushReplacementNamed(
        RouteNames.person,
        pathParameters: {'personId': person.id},
      ),
    );
    // F-006: the follow-up sheet opens on top of the new person's page.
    final rootContext = root.currentContext;
    if (followUp && rootContext != null && rootContext.mounted) {
      unawaited(FollowUpSheet.show(rootContext, personId: person.id));
    }
  }

  Future<void> _update(Person person) async {
    setState(() => _busy = true);
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final count = await ref
        .read(receiveControllerProvider.notifier)
        .update(person, _picked);
    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        appSnackBar(
          message: l10n.received_updated(count, displayLabel(person)),
        ),
      );
    unawaited(
      router.pushReplacementNamed(
        RouteNames.person,
        pathParameters: {'personId': person.id},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final card = widget.card;
    final circles = [
      for (final c in ref.watch(circlesProvider).value ?? <CircleWithCount>[])
        c.circle,
    ];
    final circleId =
        _circleId ??
        circles
            .where((c) => c.defaultKey == DefaultCircle.business)
            .firstOrNull
            ?.id ??
        circles.firstOrNull?.id;
    final match = ref.watch(receivedMatchProvider(card)).value;
    final job = [?card.title, ?card.company].join(' · ');
    final metOn = _metOn;

    return TestId(
      'screen-received-card',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.received_title)),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(card.fullName, style: text.headlineSmall),
              if (job.isNotEmpty) Text(job, style: text.bodyMedium),
              if (match != null) ...[
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  testId: 'card-received-match',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.received_match(displayLabel(match)),
                        style: text.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        testId: 'btn-received-update',
                        label: l10n.received_update(displayLabel(match)),
                        icon: Icons.sync_rounded,
                        isLoading: _busy,
                        onPressed: () => _update(match),
                      ),
                    ],
                  ),
                ),
              ],
              if (card.methods.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                SectionHeader(l10n.received_details),
                for (final (i, m) in card.methods.indexed)
                  TestId(
                    'received-method-$i',
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: Icon(m.kind.icon),
                      title: Text(m.value),
                      subtitle: Text(m.kind.label(context)),
                      value: !_unticked.contains(i),
                      onChanged: (on) => setState(
                        () => (on ?? false)
                            ? _unticked.remove(i)
                            : _unticked.add(i),
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: AppSpacing.md),
              Text(l10n.form_circle, style: text.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final c in circles)
                    CircleChip(
                      testId: 'received-circle-${c.id}',
                      label: context.circleName(c),
                      hue: accentOf(c.color),
                      selected: c.id == circleId,
                      onTap: () => setState(() => _circleId = c.id),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                testId: 'field-received-met-where',
                label: l10n.received_metWhere,
                controller: _metWhere,
                maxLength: maxMetWhereLength,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  testId: 'btn-received-met-on',
                  label: l10n.received_metOn(
                    context.storedDateText(
                      StoredDate(metOn.month, metOn.day, year: metOn.year),
                    ),
                  ),
                  icon: Icons.event_outlined,
                  variant: AppButtonVariant.text,
                  onPressed: _pickMetOn,
                ),
              ),
              TestId(
                'switch-received-follow-up',
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.received_followUp),
                  value: _followUp,
                  onChanged: (v) => setState(() => _followUp = v),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                testId: 'btn-received-add',
                label: match == null
                    ? l10n.received_add
                    : l10n.received_addAnyway,
                icon: Icons.person_add_alt_1_rounded,
                variant: match == null
                    ? AppButtonVariant.primary
                    : AppButtonVariant.secondary,
                expand: true,
                isLoading: _busy,
                onPressed: circleId == null ? null : () => _add(circleId),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

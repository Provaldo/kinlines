import 'dart:async';

import 'package:alchemist/alchemist.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Golden tests for design-system components (ADR-0010/0011/0013):
/// light + dark at 1.0x, and dark at 2.0x text scale (no clipping allowed).
///
/// Update intentionally only: `flutter test --update-goldens test/core/design_system`
void main() {
  final themes = {'light': AppTheme.light(), 'dark': AppTheme.dark()};

  void goldens(String name, Map<String, Widget> scenarios) {
    for (final MapEntry(key: themeName, value: theme) in themes.entries) {
      for (final scale in [1.0, 2.0]) {
        if (themeName == 'light' && scale != 1.0) continue;
        final suffix = scale == 1.0 ? '' : '_x2';
        unawaited(
          goldenTest(
            '$name ($themeName${scale == 1.0 ? '' : ', 2x text'})',
            fileName: '${name}_$themeName$suffix',
            textScaleFactor: scale,
            pumpBeforeTest: (tester) async {
              // Spinners never settle; give them one frame.
              await tester.pump(const Duration(milliseconds: 100));
            },
            builder: () => _Themed(
              theme: theme,
              child: GoldenTestGroup(
                columns: 1,
                children: [
                  for (final MapEntry(:key, :value) in scenarios.entries)
                    GoldenTestScenario(name: key, child: value),
                ],
              ),
            ),
          ),
        );
      }
    }
  }

  goldens('app_button', {
    'primary': AppButton(testId: 'b1', label: 'Reach out', onPressed: () {}),
    'primary with icon': AppButton(
      testId: 'b2',
      label: 'Log interaction',
      icon: Icons.add_rounded,
      onPressed: () {},
    ),
    'primary loading': AppButton(
      testId: 'b3',
      label: 'Saving',
      isLoading: true,
      onPressed: () {},
    ),
    'primary disabled': const AppButton(
      testId: 'b4',
      label: 'Reach out',
      onPressed: null,
    ),
    'secondary': AppButton(
      testId: 'b5',
      label: 'Add note',
      variant: AppButtonVariant.secondary,
      onPressed: () {},
    ),
    'text': AppButton(
      testId: 'b6',
      label: 'See all',
      variant: AppButtonVariant.text,
      onPressed: () {},
    ),
    'destructive': AppButton(
      testId: 'b7',
      label: 'Delete person',
      variant: AppButtonVariant.destructive,
      onPressed: () {},
    ),
    'destructive text': AppButton(
      testId: 'b8',
      label: 'Replace my data instead…',
      variant: AppButtonVariant.destructiveText,
      onPressed: () {},
    ),
  });

  goldens('circle_chip', {
    for (final (hue, label) in [
      (AccentHue.rose, 'Family'),
      (AccentHue.sky, 'Friends'),
      (AccentHue.magenta, 'Flirts'),
      (AccentHue.amber, 'Business'),
    ]) ...{
      '$label selected': CircleChip(
        testId: 'c-$label-s',
        label: label,
        hue: hue,
        selected: true,
        onTap: () {},
      ),
      '$label unselected': CircleChip(
        testId: 'c-$label',
        label: label,
        hue: hue,
        onTap: () {},
      ),
    },
  });

  goldens('status_badge', {
    for (final k in StatusBadgeKind.values) k.name: StatusBadge(k),
  });

  goldens('person_avatar', {
    'initials, no circle': const PersonAvatar(testId: 'a1', name: 'Nikos'),
    'small, rose': const PersonAvatar(
      testId: 'a2',
      name: 'Maria Lopez',
      hue: AccentHue.rose,
      size: PersonAvatarSize.small,
    ),
    'medium, sky, due': const PersonAvatar(
      testId: 'a3',
      name: 'Ελένη Παππά',
      hue: AccentHue.sky,
      status: StatusBadgeKind.due,
    ),
    'large, violet, on track': const PersonAvatar(
      testId: 'a4',
      name: 'Jo Smith',
      hue: AccentHue.violet,
      status: StatusBadgeKind.onTrack,
      size: PersonAvatarSize.large,
    ),
  });

  goldens('app_card', {
    'plain': const SizedBox(
      width: 320,
      child: AppCard(testId: 'k1', child: _CardBody('Private')),
    ),
    'selected, mint': SizedBox(
      width: 320,
      child: AppCard(
        testId: 'k2',
        selected: true,
        hue: AccentHue.mint,
        onTap: () {},
        child: const _CardBody('Weekly'),
      ),
    ),
  });

  goldens('app_text_field', {
    'empty': const SizedBox(
      width: 320,
      child: AppTextField(testId: 'f1', label: 'Name'),
    ),
    'with error': SizedBox(
      width: 320,
      child: AppTextField(
        testId: 'f2',
        label: 'Name',
        controller: TextEditingController(text: 'Friends'),
        errorText: 'A circle with this name already exists',
      ),
    ),
    'multiline': SizedBox(
      width: 320,
      child: AppTextField(
        testId: 'f3',
        label: 'Notes',
        multiline: true,
        controller: TextEditingController(
          text: 'Loves hiking. Allergic to cats.',
        ),
      ),
    ),
  });

  goldens('person_tile', {
    'plain': SizedBox(
      width: 360,
      child: PersonTile(
        testId: 't1',
        name: 'Maria Lopez',
        subtitle: 'Friends',
        hue: AccentHue.sky,
        onTap: () {},
      ),
    ),
    'favorite, Greek': SizedBox(
      width: 360,
      child: PersonTile(
        testId: 't2',
        name: 'Ελένη Παππά',
        subtitle: 'Family',
        hue: AccentHue.rose,
        isFavorite: true,
        onTap: () {},
      ),
    ),
  });

  goldens('app_filter_chip', {
    'selected': AppFilterChip(
      testId: 'fc1',
      label: 'All',
      selected: true,
      onTap: () {},
    ),
    'unselected with icon': AppFilterChip(
      testId: 'fc2',
      label: 'Favorites',
      icon: Icons.star_rounded,
      selected: false,
      onTap: () {},
    ),
  });

  goldens('empty_state', {
    'with action': SizedBox(
      width: 360,
      child: EmptyState(
        testId: 'e1',
        icon: Icons.diversity_1_rounded,
        title: 'Add your first person',
        message: 'Keep track of the people who matter to you.',
        action: AppButton(testId: 'ea', label: 'Add person', onPressed: () {}),
      ),
    ),
  });

  goldens('fact_card', {
    for (final (name, pinned, sensitive) in [
      ('normal', false, false),
      ('pinned', true, false),
      ('sensitive (collapsed)', false, true),
    ])
      name: SizedBox(
        width: 360,
        child: FactCard(
          testId: 'fc-$name',
          icon: Icons.auto_awesome_outlined,
          typeLabel: 'Dream',
          title: 'Big plan',
          body: 'Sail around the Greek islands.',
          pinned: pinned,
          sensitive: sensitive,
          sensitiveLabel: 'Sensitive · tap to show',
          pinnedLabel: 'Pinned',
          onTap: () {},
        ),
      ),
  });

  goldens('interaction_item', {
    for (final (name, mine, notes, who) in [
      ('mine with notes', true, 'Dinner plans for Friday.', 'You reached out'),
      ('theirs, no notes', false, null, 'They reached out'),
      ('unknown', false, 'Quick catch-up.', null),
    ])
      name: SizedBox(
        width: 360,
        child: InteractionItem(
          testId: 'ii-$name',
          icon: Icons.call_outlined,
          title: 'Call · 6:40 PM',
          notes: notes,
          emptyNotesLabel: 'No notes',
          initiatorLabel: who,
          isMine: mine,
          onTap: () {},
        ),
      ),
  });

  goldens('qr_code', {
    'card': const SizedBox(
      width: 160,
      child: QrCode(
        testId: 'qr-card',
        data: 'Ann Lee · +30 691 234 5678',
        semanticLabel: 'QR code',
      ),
    ),
  });

  goldens('pin_pad', {
    'two digits entered': Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const PinDots(testId: 'dots', entered: 2, semanticLabel: '2 digits'),
        const SizedBox(height: AppSpacing.lg),
        PinPad(
          testId: 'pin',
          onDigit: (_) {},
          onDelete: () {},
          onSubmit: () {},
          submitLabel: 'OK',
          deleteLabel: 'Delete digit',
        ),
      ],
    ),
    'disabled (wait)': PinPad(
      testId: 'pin',
      enabled: false,
      onDigit: (_) {},
      onDelete: () {},
      onSubmit: null,
      submitLabel: 'OK',
      deleteLabel: 'Delete digit',
    ),
  });

  goldens('quick_action_bar', {
    'call, SMS, WhatsApp': SizedBox(
      width: 320,
      child: QuickActionBar(
        items: [
          QuickActionItem(
            testId: 'qa-call',
            icon: Icons.phone_outlined,
            label: 'Call',
            semanticLabel: 'Call Ann',
            onTap: () {},
          ),
          QuickActionItem(
            testId: 'qa-sms',
            icon: Icons.sms_outlined,
            label: 'SMS',
            semanticLabel: 'SMS Ann',
            onTap: () {},
          ),
          QuickActionItem(
            testId: 'qa-whatsapp',
            icon: Icons.chat_bubble_outline_rounded,
            label: 'WhatsApp',
            semanticLabel: 'WhatsApp Ann',
            onTap: () {},
          ),
        ],
      ),
    ),
  });

  goldens('section_header', {
    'with action': SizedBox(
      width: 320,
      child: SectionHeader(
        'Due this week',
        action: AppButton(
          testId: 'see-all',
          label: 'See all',
          variant: AppButtonVariant.text,
          onPressed: () {},
        ),
      ),
    ),
  });
}

class _CardBody extends StatelessWidget {
  const new(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: AppSpacing.xs),
      Text(
        'Only you can see this.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );
}

/// Applies the app theme + localizations and paints the page background.
class _Themed extends StatelessWidget {
  const new({required this.theme, required this.child});

  final ThemeData theme;
  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
    data: theme,
    child: Localizations(
      locale: const Locale('en'),
      delegates: appLocalizationsDelegates,
      child: ColoredBox(
        color: theme.scaffoldBackgroundColor,
        child: DefaultTextStyle(
          style: theme.textTheme.bodyMedium!,
          child: child,
        ),
      ),
    ),
  );
}

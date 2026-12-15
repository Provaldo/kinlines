import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

/// Design-system catalog (ADR-0010). Run from apps/flutter/widgetbook:
///   flutter run -d chrome     (or -d windows)
///
/// Use cases are registered by hand on purpose: widgetbook_generator sends
/// usage telemetry over the network at build time (see tech-stack.md).
void main() => runApp(const CirclesWidgetbook());

class CirclesWidgetbook extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Widgetbook(
    directories: _directories,
    // The app uses material_ui, whose ThemeData/MaterialApp are different
    // types from the legacy flutter/material ones Widgetbook.material uses,
    // so we provide a material_ui app and theme builder ourselves.
    appBuilder: (context, child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Material(child: child),
    ),
    addons: [
      ThemeAddon<ThemeData>(
        themes: [
          WidgetbookTheme(name: 'Dark', data: AppTheme.dark()),
          WidgetbookTheme(name: 'Light', data: AppTheme.light()),
        ],
        themeBuilder: (context, theme, child) => Theme(
          data: theme,
          child: ColoredBox(
            color: theme.scaffoldBackgroundColor,
            child: DefaultTextStyle(
              style: theme.textTheme.bodyMedium!,
              child: child,
            ),
          ),
        ),
      ),
      TextScaleAddon(min: 1, max: 2, divisions: 4),
      LocalizationAddon(
        locales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
      ),
      InspectorAddon(),
      AlignmentAddon(),
    ],
  );
}

String _hueLabel(AccentHue h) => h.name;

final _directories = <WidgetbookNode>[
  WidgetbookCategory(
    name: 'Tokens',
    children: [
      WidgetbookComponent(
        name: 'Colors',
        useCases: [
          WidgetbookUseCase(name: 'Palette', builder: (_) => const _Palette()),
        ],
      ),
    ],
  ),
  WidgetbookCategory(
    name: 'Components',
    children: [
      WidgetbookComponent(
        name: 'AppButton',
        useCases: [
          WidgetbookUseCase(
            name: 'Playground',
            builder: (context) => AppButton(
              testId: 'btn-playground',
              label: context.knobs.string(
                label: 'Label',
                initialValue: 'Reach out',
              ),
              variant: context.knobs.object.dropdown(
                label: 'Variant',
                options: AppButtonVariant.values,
                labelBuilder: (v) => v.name,
              ),
              icon: context.knobs.boolean(label: 'Icon')
                  ? Icons.add_rounded
                  : null,
              isLoading: context.knobs.boolean(label: 'Loading'),
              expand: context.knobs.boolean(label: 'Expand'),
              onPressed:
                  context.knobs.boolean(label: 'Enabled', initialValue: true)
                  ? () {}
                  : null,
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'CircleChip',
        useCases: [
          WidgetbookUseCase(
            name: 'Playground',
            builder: (context) => CircleChip(
              testId: 'circle-playground',
              label: context.knobs.string(
                label: 'Label',
                initialValue: 'Friends',
              ),
              hue: context.knobs.object.dropdown(
                label: 'Hue',
                options: AccentHue.values,
                initialOption: AccentHue.sky,
                labelBuilder: _hueLabel,
              ),
              selected: context.knobs.boolean(label: 'Selected'),
              onTap: () {},
            ),
          ),
          WidgetbookUseCase(
            name: 'All hues',
            builder: (_) => Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final h in AccentHue.values) ...[
                  CircleChip(
                    testId: 'circle-${h.name}-s',
                    label: h.name,
                    hue: h,
                    selected: true,
                    onTap: () {},
                  ),
                  CircleChip(
                    testId: 'circle-${h.name}',
                    label: h.name,
                    hue: h,
                    onTap: () {},
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'StatusBadge',
        useCases: [
          WidgetbookUseCase(
            name: 'All states',
            builder: (_) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final k in StatusBadgeKind.values)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: StatusBadge(k),
                  ),
              ],
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'PersonAvatar',
        useCases: [
          WidgetbookUseCase(
            name: 'Playground',
            builder: (context) => PersonAvatar(
              testId: 'avatar-playground',
              name: context.knobs.string(
                label: 'Name',
                initialValue: 'Maria Lopez',
              ),
              hue: context.knobs.objectOrNull.dropdown(
                label: 'Circle hue',
                options: AccentHue.values,
                labelBuilder: (h) => h.name,
              ),
              status: context.knobs.objectOrNull.dropdown(
                label: 'Status',
                options: StatusBadgeKind.values,
                labelBuilder: (k) => k.name,
              ),
              size: context.knobs.object.dropdown(
                label: 'Size',
                options: PersonAvatarSize.values,
                initialOption: PersonAvatarSize.large,
                labelBuilder: (s) => s.name,
              ),
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'AppCard',
        useCases: [
          WidgetbookUseCase(
            name: 'Option card',
            builder: (context) => SizedBox(
              width: 340,
              child: AppCard(
                testId: 'card-playground',
                selected: context.knobs.boolean(label: 'Selected'),
                hue: context.knobs.objectOrNull.dropdown(
                  label: 'Hue',
                  options: AccentHue.values,
                  labelBuilder: (h) => h.name,
                ),
                onTap: () {},
                child: const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.lock_outline_rounded),
                  title: Text('Private'),
                  subtitle: Text('Only you can see this.'),
                ),
              ),
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'AppTextField',
        useCases: [
          WidgetbookUseCase(
            name: 'Playground',
            builder: (context) => SizedBox(
              width: 340,
              child: AppTextField(
                testId: 'field-playground',
                label: context.knobs.string(
                  label: 'Label',
                  initialValue: 'Name',
                ),
                errorText: context.knobs.stringOrNull(label: 'Error'),
                helperText: context.knobs.stringOrNull(label: 'Helper'),
                multiline: context.knobs.boolean(label: 'Multiline'),
                enabled: context.knobs.boolean(
                  label: 'Enabled',
                  initialValue: true,
                ),
              ),
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'PersonTile',
        useCases: [
          WidgetbookUseCase(
            name: 'Playground',
            builder: (context) => SizedBox(
              width: 360,
              child: PersonTile(
                testId: 'person-playground',
                name: context.knobs.string(
                  label: 'Name',
                  initialValue: 'Ελένη Παππά',
                ),
                subtitle: context.knobs.stringOrNull(
                  label: 'Subtitle',
                  initialValue: 'Family',
                ),
                hue: context.knobs.objectOrNull.dropdown(
                  label: 'Circle hue',
                  options: AccentHue.values,
                  labelBuilder: (h) => h.name,
                ),
                isFavorite: context.knobs.boolean(label: 'Favorite'),
                favoriteLabel: 'Favorite',
                status: context.knobs.objectOrNull.dropdown(
                  label: 'Status',
                  options: StatusBadgeKind.values,
                  labelBuilder: (k) => k.name,
                ),
                onTap: () {},
              ),
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'AppFilterChip',
        useCases: [
          WidgetbookUseCase(
            name: 'Playground',
            builder: (context) => AppFilterChip(
              testId: 'filter-playground',
              label: context.knobs.string(label: 'Label', initialValue: 'All'),
              selected: context.knobs.boolean(label: 'Selected'),
              icon: context.knobs.boolean(label: 'Icon')
                  ? Icons.star_rounded
                  : null,
              onTap: () {},
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'EmptyState',
        useCases: [
          WidgetbookUseCase(
            name: 'With action',
            builder: (context) => EmptyState(
              testId: 'empty-playground',
              icon: Icons.diversity_1_rounded,
              title: context.knobs.string(
                label: 'Title',
                initialValue: 'Add your first person',
              ),
              message: context.knobs.stringOrNull(
                label: 'Message',
                initialValue: 'Keep track of the people who matter to you.',
              ),
              action: AppButton(
                testId: 'btn-empty-playground',
                label: 'Add person',
                onPressed: () {},
              ),
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'FactCard',
        useCases: [
          WidgetbookUseCase(
            name: 'Playground',
            builder: (context) => SizedBox(
              width: 360,
              child: FactCard(
                testId: 'fact-playground',
                icon: Icons.auto_awesome_outlined,
                typeLabel: 'Dream',
                title: context.knobs.stringOrNull(label: 'Title'),
                body: context.knobs.string(
                  label: 'Text',
                  initialValue: 'Sail around the Greek islands.',
                ),
                pinned: context.knobs.boolean(label: 'Pinned'),
                sensitive: context.knobs.boolean(label: 'Sensitive'),
                sensitiveLabel: 'Sensitive · tap to show',
                pinnedLabel: 'Pinned',
                onTap: () {},
              ),
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'InteractionItem',
        useCases: [
          WidgetbookUseCase(
            name: 'Playground',
            builder: (context) => SizedBox(
              width: 360,
              child: InteractionItem(
                testId: 'interaction-playground',
                icon: Icons.call_outlined,
                title: 'Call · 6:40 PM',
                notes: context.knobs.stringOrNull(
                  label: 'Notes',
                  initialValue: 'Dinner plans for Friday.',
                ),
                emptyNotesLabel: 'No notes',
                initiatorLabel: context.knobs.stringOrNull(
                  label: 'Who',
                  initialValue: 'You reached out',
                ),
                isMine: context.knobs.boolean(
                  label: 'Mine',
                  initialValue: true,
                ),
                onTap: () {},
              ),
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'SectionHeader',
        useCases: [
          WidgetbookUseCase(
            name: 'With action',
            builder: (_) => SizedBox(
              width: 340,
              child: SectionHeader(
                'Due this week',
                action: AppButton(
                  testId: 'btn-see-all',
                  label: 'See all',
                  variant: AppButtonVariant.text,
                  onPressed: () {},
                ),
              ),
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'LetterBar',
        useCases: [
          WidgetbookUseCase(
            name: 'Latin and Greek',
            builder: (_) => SizedBox(
              height: 480,
              child: Align(
                alignment: Alignment.centerRight,
                child: LetterBar(
                  letters: const ['#', 'A', 'B', 'E', 'M', 'Z', 'Α', 'Ε', 'Μ'],
                  semanticLabel: 'Jump to letter',
                  onLetter: (_) {},
                ),
              ),
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'PinPad',
        useCases: [
          WidgetbookUseCase(
            name: 'Lock screen pad',
            builder: (_) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const PinDots(
                  testId: 'pin-dots',
                  entered: 3,
                  semanticLabel: '3 digits entered',
                ),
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
          ),
          WidgetbookUseCase(
            name: 'Disabled (wait)',
            builder: (_) => PinPad(
              testId: 'pin',
              enabled: false,
              onDigit: (_) {},
              onDelete: () {},
              onSubmit: null,
              submitLabel: 'OK',
              deleteLabel: 'Delete digit',
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'QrCode',
        useCases: [
          WidgetbookUseCase(
            name: 'Contact card',
            builder: (_) => const SizedBox(
              width: 240,
              child: QrCode(
                testId: 'qr-card',
                data: 'Ann Lee · +30 691 234 5678',
                semanticLabel: 'QR code',
              ),
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'QuickActionBar',
        useCases: [
          WidgetbookUseCase(
            name: 'Call, SMS, WhatsApp',
            builder: (_) => QuickActionBar(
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
        ],
      ),
    ],
  ),
];

/// Swatches of the current theme's tokens.
class _Palette extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final s = t.status;
    final swatches = <(String, Color, Color)>[
      ('background', c.background, c.onSurface),
      ('surface', c.surface, c.onSurface),
      ('surfaceRaised', c.surfaceRaised, c.onSurface),
      ('surfaceHighest', c.surfaceHighest, c.onSurface),
      ('primary', c.primary, c.onPrimary),
      ('primaryContainer', c.primaryContainer, c.onPrimaryContainer),
      ('onTrack', s.onTrack, c.background),
      ('dueSoon', s.dueSoon, c.background),
      ('due', s.due, c.background),
      ('overdue', s.overdue, c.background),
      for (final h in AccentHue.values)
        (h.name, t.accents.of(h).container, t.accents.of(h).onContainer),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          Container(
            width: 160,
            height: 72,
            decoration: BoxDecoration(
              gradient: AppGradients.brand,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            alignment: Alignment.center,
            child: Text(
              'brand gradient',
              style: AppTypography.labelLarge.copyWith(color: c.onGradient),
            ),
          ),
          for (final (name, bg, fg) in swatches)
            Container(
              width: 160,
              height: 72,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: c.outlineSubtle),
              ),
              alignment: Alignment.center,
              child: Text(
                name,
                style: AppTypography.labelLarge.copyWith(color: fg),
              ),
            ),
        ],
      ),
    );
  }
}

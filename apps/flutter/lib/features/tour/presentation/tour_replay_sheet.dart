import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/tour/domain/tour_parts.dart';
import 'package:kinlines/features/tour/presentation/tour_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Take the tour (F-014 change 1, AC10): the whole tour or one
/// part, replayed on sample data.
Future<void> showTourReplay(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => const _ReplaySheet(),
);

class _ReplaySheet extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final options = <(String, String, IconData, List<TourPart>)>[
      ('whole', l10n.tour_partWhole, Icons.tour_outlined, wholeTour),
      ('map', l10n.tour_partIntro, Icons.map_outlined, introParts),
      (
        'reach-out',
        l10n.nav_reachOut,
        Icons.waving_hand_outlined,
        const [TourPart.reachOut],
      ),
      (
        'people',
        l10n.nav_people,
        Icons.people_outline_rounded,
        const [TourPart.people],
      ),
      (
        'person',
        l10n.tour_partPerson,
        Icons.person_outline_rounded,
        const [TourPart.person],
      ),
      (
        'upcoming',
        l10n.nav_upcoming,
        Icons.event_outlined,
        const [TourPart.upcoming],
      ),
      (
        'settings',
        l10n.nav_settings,
        Icons.settings_outlined,
        const [TourPart.settings],
      ),
    ];
    return TestId(
      'sheet-tour-replay',
      child: Padding(
        padding: sheetInsets(context),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                title: Semantics(
                  header: true,
                  child: Text(l10n.settings_tour, style: text.titleMedium),
                ),
              ),
              for (final (id, label, icon, parts) in options)
                TestId(
                  'tour-part-$id',
                  child: ListTile(
                    leading: Icon(icon),
                    title: Text(label),
                    onTap: () {
                      // Started before the sheet closes, so closing it
                      // can't start the page's own part instead.
                      ref.read(tourProvider.notifier).replay(parts);
                      Navigator.of(context).pop();
                    },
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}

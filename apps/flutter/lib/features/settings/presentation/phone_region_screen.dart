import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/features/contact_methods/domain/phone_regions.dart';
import 'package:kinlines/features/settings/presentation/phone_region_controller.dart';
import 'package:material_ui/material_ui.dart';

/// "Automatic (Greece)" / "Greece" for the Settings row.
String phoneRegionLabel(
  BuildContext context, {
  required String? picked,
  required String? device,
}) {
  final l10n = context.l10n;
  if (picked != null) return l10n.country_name(picked);
  return device == null
      ? l10n.settings_phoneRegionAutoUnknown
      : l10n.settings_phoneRegionAuto(l10n.country_name(device.toUpperCase()));
}

/// Settings → Country for phone numbers (ADR-0018).
/// Test id: `screen-phone-region`.
class PhoneRegionScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final picked = ref.watch(phoneRegionSettingProvider).value;
    final device = ref.watch(deviceRegionProvider).value;
    final controller = ref.read(phoneRegionControllerProvider.notifier);
    final countries = phoneRegions.keys.toList()
      ..sort((a, b) => l10n.country_name(a).compareTo(l10n.country_name(b)));
    Widget check(bool on) => on
        // ListTile.selected already tells screen readers.
        ? const Icon(Icons.check_rounded)
        : const SizedBox.shrink();

    return TestId(
      'screen-phone-region',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.settings_phoneRegion)),
        body: ListView.builder(
          itemCount: countries.length + 2,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  l10n.settings_phoneRegionHelp,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              );
            }
            if (i == 1) {
              return TestId(
                'region-auto',
                child: ListTile(
                  selected: picked == null,
                  title: Text(
                    phoneRegionLabel(context, picked: null, device: device),
                  ),
                  subtitle: Text(l10n.settings_phoneRegionAutoHelp),
                  trailing: check(picked == null),
                  onTap: () => controller.set(null),
                ),
              );
            }
            final code = countries[i - 2];
            return TestId(
              'region-$code',
              child: ListTile(
                selected: picked == code,
                title: Text(l10n.country_name(code)),
                subtitle: Text(
                  l10n.settings_callingCode(phoneRegions[code]!.code),
                ),
                trailing: check(picked == code),
                onTap: () => controller.set(code),
              ),
            );
          },
        ),
      ),
    );
  }
}

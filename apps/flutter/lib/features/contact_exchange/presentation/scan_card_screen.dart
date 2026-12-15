import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/contact_exchange/data/vcard_codec.dart';
import 'package:material_ui/material_ui.dart';

enum _Step { explain, scanning, denied }

/// People "+" → Scan a card (F-015 AC5). Explainer before the camera; a QR
/// that isn't a contact says so and scanning goes on.
/// Test id: `screen-scan-card`.
class ScanCardScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ScanCardScreen> createState() => _ScanCardScreenState();
}

class _ScanCardScreenState extends ConsumerState<ScanCardScreen> {
  _Step _step = _Step.explain;
  var _notACard = false;
  var _done = false;

  void _onScan(String text) {
    if (_done) return;
    final cards = const VCardCodec().decode(text);
    if (cards.isEmpty) {
      if (!_notACard) setState(() => _notACard = true);
      return;
    }
    _done = true;
    context.pushReplacementNamed(RouteNames.receivedCard, extra: cards);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final denied = SingleChildScrollView(
      child: EmptyState(
        testId: 'empty-camera-denied',
        icon: Icons.no_photography_outlined,
        title: l10n.scan_deniedTitle,
        message: l10n.scan_deniedBody,
        action: AppButton(
          testId: 'btn-open-settings',
          label: l10n.import_openSettings,
          icon: Icons.settings_outlined,
          onPressed: () => ref.read(contactsSourceProvider).openSettings(),
        ),
      ),
    );

    return TestId(
      'screen-scan-card',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.scan_title)),
        body: switch (_step) {
          _Step.explain => SingleChildScrollView(
            child: EmptyState(
              testId: 'empty-camera-explainer',
              icon: Icons.qr_code_scanner_rounded,
              title: l10n.scan_explainTitle,
              message: l10n.scan_explainBody,
              action: AppButton(
                testId: 'btn-start-camera',
                label: l10n.scan_start,
                icon: Icons.photo_camera_outlined,
                onPressed: () => setState(() => _step = _Step.scanning),
              ),
            ),
          ),
          _Step.denied => denied,
          _Step.scanning => Column(
            children: [
              Expanded(
                child: ref
                    .watch(cardScannerProvider)
                    .build(
                      onScan: _onScan,
                      onDenied: () => setState(() => _step = _Step.denied),
                      denied: denied,
                    ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  _notACard ? l10n.scan_notACard : l10n.scan_hint,
                  key: const Key('scan-status'),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        },
      ),
    );
  }
}

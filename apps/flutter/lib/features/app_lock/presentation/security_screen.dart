import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/app_lock/domain/lock_settings.dart';
import 'package:kinlines/features/app_lock/presentation/app_lock_controller.dart';
import 'package:kinlines/features/app_lock/presentation/lock_labels.dart';
import 'package:kinlines/features/app_lock/presentation/lock_screen.dart';
import 'package:kinlines/features/app_lock/presentation/set_pin_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Security (F-012). Test id: `screen-security`.
class SecurityScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  AppLock get _ctrl => ref.read(appLockProvider.notifier);

  @override
  void initState() {
    super.initState();
    // Fingerprints may have been added in the phone's settings meanwhile.
    unawaited(_ctrl.refreshBiometrics());
  }

  Future<void> _turnOn() async {
    final pin = await SetPinScreen.show(context);
    if (pin == null || !mounted) return;
    var method = LockMethod.pin;
    if (ref.read(appLockProvider).biometricsAvailable) {
      final picked = await showDialog<LockMethod>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const _ChooseMethodDialog(),
      );
      method = picked ?? LockMethod.biometric;
    }
    await _ctrl.enable(pin: pin, method: method);
  }

  Future<void> _turnOff() async {
    if (await confirmIdentity(context, ref)) await _ctrl.disable();
  }

  Future<void> _setMethod(LockMethod? method) async {
    if (method == null) return;
    if (method == ref.read(appLockProvider).settings.method) return;
    if (await confirmIdentity(context, ref)) await _ctrl.setMethod(method);
  }

  Future<void> _changePin() async {
    if (!await confirmIdentity(context, ref) || !mounted) return;
    final pin = await SetPinScreen.show(context);
    if (pin != null) await _ctrl.changePin(pin);
  }

  Future<void> _pickTimeout() async {
    final current = ref.read(appLockProvider).settings.timeout;
    final picked = await showDialog<Duration>(
      context: context,
      builder: (_) => _TimeoutDialog(current: current),
    );
    if (picked != null) await _ctrl.setTimeout(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(appLockProvider);
    final s = state.settings;
    final c = context.tokens.colors;
    return TestId(
      'screen-security',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.security_title)),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TestId(
                'switch-app-lock',
                child: SwitchListTile(
                  secondary: const Icon(Icons.lock_outline_rounded),
                  title: Text(l10n.security_appLock),
                  subtitle: Text(l10n.security_appLockHelp),
                  value: s.enabled,
                  onChanged: (on) => on ? _turnOn() : _turnOff(),
                ),
              ),
              if (s.enabled) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: SectionHeader(l10n.security_unlockWith),
                ),
                RadioGroup<LockMethod>(
                  groupValue: s.method,
                  onChanged: _setMethod,
                  child: Column(
                    children: [
                      TestId(
                        'method-biometric',
                        child: RadioListTile<LockMethod>(
                          value: LockMethod.biometric,
                          enabled: state.biometricsAvailable,
                          title: Text(l10n.security_methodBiometric),
                          subtitle: Text(
                            state.biometricsAvailable
                                ? l10n.security_methodBiometricHelp
                                : l10n.security_methodBiometricMissing,
                          ),
                        ),
                      ),
                      TestId(
                        'method-pin',
                        child: RadioListTile<LockMethod>(
                          value: LockMethod.pin,
                          title: Text(l10n.security_methodPin),
                        ),
                      ),
                    ],
                  ),
                ),
                // AC7: biometrics chosen but gone.
                if (s.method == LockMethod.biometric &&
                    !state.biometricsAvailable)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    child: Text(
                      l10n.security_biometricFallback,
                      key: const ValueKey('security-biometric-fallback'),
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: c.onSurfaceMuted),
                    ),
                  ),
                const Divider(),
                TestId(
                  'security-lock-after',
                  child: ListTile(
                    leading: const Icon(Icons.timer_outlined),
                    title: Text(l10n.security_lockAfter),
                    subtitle: Text(lockTimeoutLabel(s.timeout, l10n)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _pickTimeout,
                  ),
                ),
                TestId(
                  'security-change-pin',
                  child: ListTile(
                    leading: const Icon(Icons.pin_outlined),
                    title: Text(l10n.security_changePin),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _changePin,
                  ),
                ),
              ],
              const Divider(),
              TestId(
                'switch-hide-recents',
                child: SwitchListTile(
                  secondary: const Icon(Icons.visibility_off_outlined),
                  title: Text(l10n.security_hideInRecents),
                  subtitle: Text(l10n.security_hideInRecentsHelp),
                  value: s.hideInRecents,
                  onChanged: (v) => _ctrl.setHideInRecents(hidden: v),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChooseMethodDialog extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SimpleDialog(
      title: Text(l10n.security_chooseMethodTitle),
      children: [
        for (final m in LockMethod.values)
          TestId(
            'choose-method-${m.name}',
            child: SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(m),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Text(lockMethodLabel(m, l10n)),
              ),
            ),
          ),
      ],
    );
  }
}

class _TimeoutDialog extends StatelessWidget {
  const new({required this.current});

  final Duration current;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.security_lockAfter),
      contentPadding: const EdgeInsets.only(top: AppSpacing.md),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Text(l10n.security_lockAfterHelp),
            ),
            RadioGroup<Duration>(
              groupValue: current,
              onChanged: (d) => Navigator.of(context).pop(d),
              child: Column(
                children: [
                  for (final d in lockTimeoutChoices)
                    TestId(
                      'timeout-${d.inSeconds}',
                      child: RadioListTile<Duration>(
                        value: d,
                        title: Text(lockTimeoutLabel(d, l10n)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

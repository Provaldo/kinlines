import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/platform/authenticator.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/app_lock/domain/lock_rules.dart';
import 'package:kinlines/features/app_lock/presentation/app_lock_controller.dart';
import 'package:kinlines/features/app_lock/presentation/pin_entry.dart';
import 'package:kinlines/features/backup/presentation/backup_flows.dart';
import 'package:material_ui/material_ui.dart';

/// The lock screen (F-012), or with [confirm] the "Confirm it's you" screen
/// for sensitive actions (BR-LOCK-06), which pops `true` on success.
/// Test ids: `screen-lock` / `screen-confirm-identity`.
class LockScreen extends ConsumerStatefulWidget {
  const new({this.confirm = false, super.key});

  final bool confirm;

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String? _message;
  var _messageIsError = false;
  var _errors = 0;
  Timer? _ticker;

  /// "Forgot PIN" verified: choosing a new PIN.
  var _newPin = false;

  AppLock get _ctrl => ref.read(appLockProvider.notifier);

  @override
  void initState() {
    super.initState();
    if (ref.read(appLockProvider).usesBiometrics) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _biometrics());
    }
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_waitLeft() != null || _waiting) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// Whether the last build showed a wait (to redraw once when it ends).
  var _waiting = false;

  Duration? _waitLeft() => remainingWait(
    ref.read(appLockProvider).attempts,
    ref.read(clockProvider).now(),
  );

  void _done() {
    if (widget.confirm && mounted) Navigator.of(context).pop(true);
  }

  Future<void> _biometrics() async {
    final l10n = context.l10n;
    final reason = widget.confirm ? l10n.lock_confirmReason : l10n.lock_reason;
    final outcome = await _ctrl.checkBiometrics(
      reason,
      unlock: !widget.confirm,
    );
    if (!mounted) return;
    switch (outcome) {
      case AuthOutcome.success:
        _done();
      case AuthOutcome.lockedOut:
        setState(() {
          _message = l10n.lock_lockedOut;
          _messageIsError = true;
        });
      case AuthOutcome.cancelled ||
          AuthOutcome.unavailable ||
          AuthOutcome.failed:
        break;
    }
  }

  Future<void> _pin(String pin) async {
    final l10n = context.l10n;
    final result = await _ctrl.checkPin(pin, unlock: !widget.confirm);
    if (!mounted) return;
    switch (result) {
      case PinAccepted():
        _done();
      case PinWrong(:final triesLeft, :final wait):
        setState(() {
          _errors++;
          _messageIsError = true;
          _message = wait == null ? l10n.lock_wrongPin(triesLeft) : null;
        });
      case PinWaiting():
        setState(() {});
    }
  }

  Future<void> _forgot() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    if (!await _ctrl.canVerifyWithPhone()) {
      if (!mounted) return;
      final deleteAll = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(l10n.lock_noRecoveryTitle),
          content: Text(l10n.lock_noRecoveryDelete),
          actions: [
            AppButton(
              testId: 'btn-lock-delete-all',
              label: l10n.lock_deleteAll,
              variant: AppButtonVariant.destructiveText,
              onPressed: () => Navigator.of(dialog).pop(true),
            ),
            AppButton(
              testId: 'btn-lock-no-recovery-ok',
              label: l10n.pin_ok,
              variant: AppButtonVariant.text,
              onPressed: () => Navigator.of(dialog).pop(false),
            ),
          ],
        ),
      );
      // BR-LOCK-05: the only way back in, behind its own confirmation.
      if ((deleteAll ?? false) && mounted) {
        await startDeleteAll(context, ref, fromLockScreen: true);
      }
      return;
    }
    final outcome = await _ctrl.verifyWithPhone(l10n.lock_forgotReason);
    if (outcome == AuthOutcome.success && navigator.mounted) {
      setState(() => _newPin = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(appLockProvider);
    final wait = _waitLeft();
    _waiting = wait != null;

    final Widget content;
    if (_newPin) {
      content = NewPinEntry(title: l10n.pin_newTitle, onDone: _ctrl.resetPin);
    } else {
      content = PinEntry(
        title: widget.confirm ? l10n.lock_confirmTitle : l10n.lock_title,
        message: wait != null
            ? l10n.lock_wait(_mmss(wait))
            : _message ?? l10n.lock_enterPin,
        messageIsError: wait != null || _messageIsError,
        enabled: wait == null,
        errorCount: _errors,
        onSubmit: _pin,
        below: Column(
          children: [
            if (state.usesBiometrics)
              AppButton(
                testId: 'btn-unlock-biometrics',
                label: l10n.lock_useBiometrics,
                icon: Icons.fingerprint_rounded,
                variant: AppButtonVariant.secondary,
                onPressed: _biometrics,
              ),
            if (!widget.confirm)
              AppButton(
                testId: 'btn-forgot-pin',
                label: l10n.lock_forgotPin,
                variant: AppButtonVariant.text,
                onPressed: _forgot,
              ),
          ],
        ),
      );
    }

    return TestId(
      widget.confirm ? 'screen-confirm-identity' : 'screen-lock',
      child: Scaffold(
        appBar: widget.confirm
            ? AppBar(
                leading: TestId(
                  'btn-close',
                  child: IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      semanticLabel: l10n.lock_close,
                    ),
                    tooltip: l10n.lock_close,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
              )
            : null,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!widget.confirm) ...[
                    Icon(
                      Icons.lock_outline_rounded,
                      size: AppSizes.avatarMd,
                      color: context.tokens.colors.primary,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  content,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _mmss(Duration d) {
  final s = d.inSeconds + (d.inMilliseconds % 1000 > 0 ? 1 : 0);
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// BR-LOCK-06: asks for the lock before a sensitive action. True when the
/// lock is off or the user confirmed.
Future<bool> confirmIdentity(BuildContext context, WidgetRef ref) async {
  if (!ref.read(appLockProvider).settings.enabled) return true;
  final ok = await Navigator.of(context, rootNavigator: true).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const LockScreen(confirm: true),
    ),
  );
  return ok ?? false;
}

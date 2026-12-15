import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/app_lock/domain/lock_rules.dart';
import 'package:material_ui/material_ui.dart';

/// Title, message, dots and pad for entering a PIN (F-012). Owns the
/// digits; clears them after every submit.
class PinEntry extends StatefulWidget {
  const new({
    required this.title,
    required this.onSubmit,
    this.message,
    this.messageIsError = false,
    this.enabled = true,
    this.errorCount = 0,
    this.below,
    super.key,
  });

  final String title;
  final String? message;
  final bool messageIsError;

  /// False during a wait (BR-LOCK-04).
  final bool enabled;

  /// Grows on each wrong PIN; shakes the dots.
  final int errorCount;
  final Future<void> Function(String pin) onSubmit;

  /// Extra actions under the pad (biometrics, Forgot PIN).
  final Widget? below;

  @override
  State<PinEntry> createState() => _PinEntryState();
}

class _PinEntryState extends State<PinEntry> {
  var _pin = '';
  var _busy = false;

  bool get _enabled => widget.enabled && !_busy;

  void _digit(String d) {
    if (_pin.length < maxPinLength) setState(() => _pin += d);
  }

  void _delete() {
    if (_pin.isNotEmpty) {
      setState(() => _pin = _pin.substring(0, _pin.length - 1));
    }
  }

  Future<void> _submit() async {
    final pin = _pin;
    setState(() => _busy = true);
    try {
      await widget.onSubmit(pin);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _pin = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.tokens.colors;
    final message = widget.message;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            widget.title,
            style: Theme.of(context).textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          liveRegion: true,
          child: Text(
            message ?? '',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: widget.messageIsError ? c.error : c.onSurfaceMuted,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        PinDots(
          testId: 'pin-dots',
          entered: _pin.length,
          errorCount: widget.errorCount,
          semanticLabel: l10n.pin_entered(_pin.length),
        ),
        const SizedBox(height: AppSpacing.xl),
        PinPad(
          testId: 'pin',
          enabled: _enabled,
          onDigit: _digit,
          onDelete: _delete,
          onSubmit: _pin.length >= minPinLength ? _submit : null,
          submitLabel: l10n.pin_ok,
          deleteLabel: l10n.pin_delete,
        ),
        if (widget.below case final below?) ...[
          const SizedBox(height: AppSpacing.lg),
          below,
        ],
      ],
    );
  }
}

/// Choosing a PIN: enter it, check BR-LOCK-03, enter it again (F-012 AC1).
class NewPinEntry extends StatefulWidget {
  const new({required this.title, required this.onDone, super.key});

  final String title;
  final Future<void> Function(String pin) onDone;

  @override
  State<NewPinEntry> createState() => _NewPinEntryState();
}

class _NewPinEntryState extends State<NewPinEntry> {
  String? _first;
  String? _error;
  var _errors = 0;

  Future<void> _submit(String pin) async {
    final l10n = context.l10n;
    final first = _first;
    if (first == null) {
      final problem = checkNewPin(pin);
      setState(() {
        if (problem == null) {
          _first = pin;
          _error = null;
        } else {
          _errors++;
          _error = switch (problem) {
            PinProblem.tooShort => l10n.pin_tooShort,
            PinProblem.tooSimple ||
            PinProblem.tooLong ||
            PinProblem.notDigits => l10n.pin_tooSimple,
          };
        }
      });
    } else if (pin != first) {
      setState(() {
        _first = null;
        _errors++;
        _error = l10n.pin_mismatch;
      });
    } else {
      await widget.onDone(pin);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final confirming = _first != null;
    return PinEntry(
      key: ValueKey(confirming),
      title: confirming ? l10n.pin_confirmTitle : widget.title,
      message: _error ?? (confirming ? null : l10n.pin_setHelp),
      messageIsError: _error != null,
      errorCount: _errors,
      onSubmit: _submit,
    );
  }
}

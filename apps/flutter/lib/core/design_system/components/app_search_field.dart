import 'dart:async';

import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// How long typing must pause before a search runs (owner, 2026-12-13).
const appSearchDebounce = Duration(milliseconds: 300);

/// Overrides [appSearchDebounce] below it. Widget tests put
/// `SearchDebounce(duration: Duration.zero, …)` around the app so searches run
/// at once; the app itself never needs it.
class SearchDebounce extends InheritedWidget {
  const new({required this.duration, required super.child, super.key});

  final Duration duration;

  static Duration of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SearchDebounce>()?.duration ??
      appSearchDebounce;

  @override
  bool updateShouldNotify(SearchDebounce oldWidget) =>
      duration != oldWidget.duration;
}

/// Every search or filter-as-you-type box in the app
/// (docs/engineering/conventions: "Text inputs"; `check_rules`
/// `search-field`). [onChanged] runs once typing pauses for
/// [appSearchDebounce], at once on the keyboard's search key, and with `''` on
/// the ✕ that clears the text. Test ids: `field-<name>` and
/// `field-<name>-clear`.
class AppSearchField extends StatefulWidget {
  const new({
    required this.testId,
    required this.label,
    required this.onChanged,
    this.controller,
    this.autofocus = false,
    this.icon = Icons.search_rounded,
    this.textCapitalization = TextCapitalization.none,
    super.key,
  });

  final String testId;
  final String label;

  /// The text to search for, debounced.
  final ValueChanged<String> onChanged;

  /// Optional, when the screen also reads or sets the text.
  final TextEditingController? controller;
  final bool autofocus;
  final IconData icon;

  /// Words, when the text may also become a name (important people).
  final TextCapitalization textCapitalization;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  TextEditingController? _own;
  TextEditingController get _controller =>
      widget.controller ?? (_own ??= TextEditingController());
  Timer? _timer;
  late bool _hasText = _controller.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(AppSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.controller ?? _own;
    if (old != _controller) {
      old?.removeListener(_onText);
      _controller.addListener(_onText);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.removeListener(_onText);
    _own?.dispose();
    super.dispose();
  }

  /// Shows or hides the ✕ (also when the screen sets the text).
  void _onText() {
    final hasText = _controller.text.isNotEmpty;
    if (hasText != _hasText) setState(() => _hasText = hasText);
  }

  void _changed(String value) {
    _timer?.cancel();
    final wait = SearchDebounce.of(context);
    if (wait == Duration.zero) {
      widget.onChanged(value);
    } else {
      _timer = Timer(wait, () => widget.onChanged(value));
    }
  }

  void _now(String value) {
    _timer?.cancel();
    widget.onChanged(value);
  }

  void _clear() {
    _controller.clear();
    _now('');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TestId(
      widget.testId,
      child: TextField(
        controller: _controller,
        autofocus: widget.autofocus,
        onChanged: _changed,
        onSubmitted: _now,
        textInputAction: TextInputAction.search,
        textCapitalization: widget.textCapitalization,
        decoration: InputDecoration(
          labelText: widget.label,
          prefixIcon: Icon(widget.icon),
          suffixIcon: _hasText
              ? TestId(
                  '${widget.testId}-clear',
                  child: IconButton(
                    tooltip: l10n.search_clear,
                    icon: Icon(
                      Icons.close_rounded,
                      semanticLabel: l10n.search_clear,
                    ),
                    onPressed: _clear,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

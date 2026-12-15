import 'dart:async';

import 'package:flutter/services.dart';
import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The A–Z bar on the right of a people list (F-001 change 2, BR-PERSON-09).
/// Tap or drag along it: [onLetter] is called with the letter under the
/// finger, and that letter is shown big next to the finger. Screen readers
/// get one adjustable control ("Jump to letter", swipe up / down).
///
/// Test ids: `[testId]` (the bar), `[testId]-bubble` (while dragging).
class LetterBar extends StatefulWidget {
  const new({
    required this.letters,
    required this.onLetter,
    required this.semanticLabel,
    this.testId = 'letter-bar',
    super.key,
  });

  /// In list order, e.g. `['#', 'A', 'B', 'Α', 'Β']`.
  final List<String> letters;
  final ValueChanged<String> onLetter;

  /// Read by screen readers, e.g. "Jump to letter".
  final String semanticLabel;
  final String testId;

  @override
  State<LetterBar> createState() => _LetterBarState();
}

class _LetterBarState extends State<LetterBar> {
  /// The letter under the finger and where it is (bar coordinates).
  int? _active;
  double _y = 0;

  /// The last letter chosen, for the screen reader's up / down.
  int _current = 0;

  void _at(double y, double height) {
    final n = widget.letters.length;
    final i = (y / height * n).floor().clamp(0, n - 1);
    setState(() => _y = y.clamp(0, height));
    if (i == _active) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _active = _current = i);
    widget.onLetter(widget.letters[i]);
  }

  void _end() => setState(() => _active = null);

  void _step(int by) {
    final i = (_current + by).clamp(0, widget.letters.length - 1);
    setState(() => _current = i);
    widget.onLetter(widget.letters[i]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final letters = widget.letters;
    if (letters.length < 2) return const SizedBox.shrink();
    final current = letters[_current.clamp(0, letters.length - 1)];

    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final hasNext = _current + 1 < letters.length;
        final hasPrevious = _current > 0;
        return Semantics(
          label: widget.semanticLabel,
          value: current,
          increasedValue: hasNext ? letters[_current + 1] : null,
          decreasedValue: hasPrevious ? letters[_current - 1] : null,
          onIncrease: hasNext ? () => _step(1) : null,
          onDecrease: hasPrevious ? () => _step(-1) : null,
          excludeSemantics: true,
          child: TestId(
            widget.testId,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _at(d.localPosition.dy, height),
                  onTapUp: (_) => _end(),
                  onVerticalDragStart: (d) => _at(d.localPosition.dy, height),
                  onVerticalDragUpdate: (d) => _at(d.localPosition.dy, height),
                  onVerticalDragEnd: (_) => _end(),
                  onVerticalDragCancel: _end,
                  child: SizedBox(
                    width: AppSizes.letterBar,
                    height: height,
                    child: Column(
                      children: [
                        for (final (i, l) in letters.indexed)
                          Expanded(
                            child: Center(
                              child: FittedBox(
                                child: Text(
                                  l,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: i == _active
                                        ? colors.primary
                                        : colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (_active case final i?)
                  PositionedDirectional(
                    end: AppSizes.letterBar + AppSpacing.sm,
                    top: _y - AppSizes.letterBubble / 2,
                    child: IgnorePointer(
                      child: TestId(
                        '${widget.testId}-bubble',
                        child: Container(
                          width: AppSizes.letterBubble,
                          height: AppSizes.letterBubble,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            letters[i],
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

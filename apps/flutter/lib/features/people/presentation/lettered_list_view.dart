import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// A lazily built list with the A–Z bar on the right (F-001 change 2,
/// BR-PERSON-09): People in A–Z order and the person picker. [letters] maps
/// each letter to the index of its first item, in list order; without it (or
/// with a single letter) there is no bar.
class LetteredListView extends StatefulWidget {
  const new({
    required this.itemCount,
    required this.itemBuilder,
    this.letters = const {},
    this.padding,
    super.key,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final Map<String, int> letters;
  final EdgeInsetsGeometry? padding;

  @override
  State<LetteredListView> createState() => _LetteredListViewState();
}

class _LetteredListViewState extends State<LetteredListView> {
  final _controller = ScrollController();

  /// A key on each letter's first item, so a jump can land exactly on it.
  final _keys = <int, GlobalKey>{};

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  GlobalKey _keyFor(int index) => _keys.putIfAbsent(index, GlobalKey.new);

  /// Rows are built lazily and their heights differ, so: jump to an estimate,
  /// then, once the row is built, snap it to the top.
  void _jumpTo(int index) {
    void attempt(int triesLeft) {
      if (!mounted || !_controller.hasClients) return;
      if (_keyFor(index).currentContext case final row?) {
        Scrollable.ensureVisible(row);
        return;
      }
      if (triesLeft == 0) return;
      final position = _controller.position;
      final built = [
        for (final MapEntry(:key, :value) in _keys.entries)
          if (value.currentContext != null) key,
      ];
      final double target;
      if (built.isEmpty) {
        // Nothing to go by yet: the average row height so far.
        final total = position.maxScrollExtent + position.viewportDimension;
        target = total * index / widget.itemCount;
      } else {
        // Overshot or not far enough: a screen at a time towards it.
        final up = built.every((i) => i > index);
        target =
            position.pixels +
            (up ? -position.viewportDimension : position.viewportDimension);
      }
      _controller.jumpTo(target.clamp(0, position.maxScrollExtent));
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => attempt(triesLeft - 1),
      );
    }

    attempt(30);
  }

  @override
  Widget build(BuildContext context) {
    final starts = widget.letters.values.toSet();
    final list = ListView.builder(
      controller: _controller,
      padding: widget.padding,
      itemCount: widget.itemCount,
      itemBuilder: (context, i) => starts.contains(i)
          ? KeyedSubtree(key: _keyFor(i), child: widget.itemBuilder(context, i))
          : widget.itemBuilder(context, i),
    );
    if (widget.letters.length < 2) return list;
    return Stack(
      children: [
        // Room for the bar, so it never covers a row's end.
        Padding(
          padding: const EdgeInsetsDirectional.only(end: AppSizes.letterBar),
          child: list,
        ),
        PositionedDirectional(
          end: 0,
          top: AppSpacing.sm,
          bottom: AppSpacing.sm,
          child: LetterBar(
            letters: widget.letters.keys.toList(),
            semanticLabel: context.l10n.people_letterBar,
            onLetter: (l) => _jumpTo(widget.letters[l]!),
          ),
        ),
      ],
    );
  }
}

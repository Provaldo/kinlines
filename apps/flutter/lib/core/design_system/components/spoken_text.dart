import 'package:material_ui/material_ui.dart';

/// [text] on screen, [spoken] for screen readers: short forms like "Sun 6" or
/// "Fri, Mar 14" are read as words ("sun") or letter by letter, so dates get
/// a spoken label in full ("Sunday, December 6") (ISSUE-016). With [spoken]
/// null or equal to [text], it's a plain [Text].
class SpokenText extends StatelessWidget {
  const new(this.text, {this.spoken, this.style, super.key});

  final String text;
  final String? spoken;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final child = Text(text, style: style);
    final label = spoken;
    if (label == null || label == text) return child;
    return Semantics(label: label, excludeSemantics: true, child: child);
  }
}

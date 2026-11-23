import 'package:material_ui/material_ui.dart';

/// Attaches a stable test id as both a widget [Key] (widget tests:
/// `find.byKey(const Key('btn-save'))`) and a semantics identifier
/// (Maestro / platform accessibility tree). See docs/design/components.md.
class TestId extends StatelessWidget {
  const new(this.id, {required this.child, super.key});

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: id,
    child: KeyedSubtree(key: ValueKey(id), child: child),
  );
}

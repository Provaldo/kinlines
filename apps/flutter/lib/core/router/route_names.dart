/// Route names and paths. Navigate by name: `context.goNamed(RouteNames.x)`.
abstract final class RouteNames {
  static const people = 'people';
  static const settings = 'settings';
  static const circles = 'circles';
}

abstract final class RoutePaths {
  static const people = '/people';
  static const settings = '/settings';

  /// Relative to [settings].
  static const circles = 'circles';
}

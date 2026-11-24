/// Opens other apps (ADR-0017). Plain interface so features and tests don't
/// depend on `url_launcher`.
abstract interface class Launcher {
  /// Whether the OS has an app for [uri] (only schemes declared in the
  /// manifest `<queries>` / iOS `LSApplicationQueriesSchemes` can be seen).
  Future<bool> canOpen(Uri uri);

  /// Opens [uri] in another app. False if nothing could open it.
  Future<bool> open(Uri uri);
}

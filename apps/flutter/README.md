# Kinlines: Flutter app

Read [`CLAUDE.md`](CLAUDE.md) and [`docs/`](docs/) first. Setup: [`/docs/engineering/setup.md`](../../docs/engineering/setup.md).

```
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
flutter run --flavor dev -t lib/main_dev.dart
```

import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/export/data/export_service.dart';
import 'package:kinlines/features/export/domain/export_rules.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'export_providers.g.dart';

@riverpod
ExportService exportService(Ref ref) => ExportService(
  files: ref.watch(backupFilesProvider),
  clock: ref.watch(clockProvider),
);

/// What the Export screen counts and exports: read once when it opens.
@riverpod
Future<ExportData> exportData(Ref ref) =>
    ExportReader(ref.watch(appDatabaseProvider)).load();

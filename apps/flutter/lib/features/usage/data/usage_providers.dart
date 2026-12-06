import 'package:circles/core/database/database_providers.dart';
import 'package:circles/features/usage/data/drift_usage_repository.dart';
import 'package:circles/features/usage/domain/usage_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'usage_providers.g.dart';

/// F-017. In the tour's sandbox this reads the sandbox database, so the
/// sample pages never count into the user's data (BR-USAGE-02).
@Riverpod(keepAlive: true)
UsageRepository usageRepository(Ref ref) =>
    DriftUsageRepository(ref.watch(appDatabaseProvider));

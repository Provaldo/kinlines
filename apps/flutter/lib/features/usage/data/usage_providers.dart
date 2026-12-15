import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/features/usage/data/drift_usage_repository.dart';
import 'package:kinlines/features/usage/data/http_usage_sender.dart';
import 'package:kinlines/features/usage/domain/usage_repository.dart';
import 'package:kinlines/features/usage/domain/usage_sender.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'usage_providers.g.dart';

/// F-017. In the tour's sandbox this reads the sandbox database, so the
/// sample pages never count into the user's data (BR-USAGE-02).
@Riverpod(keepAlive: true)
UsageRepository usageRepository(Ref ref) =>
    DriftUsageRepository(ref.watch(appDatabaseProvider));

/// F-017 change 7 (ADR-0024): sends a report when the user taps Send.
/// Overridden in tests with a fake.
@Riverpod(keepAlive: true)
UsageSender usageSender(Ref ref) =>
    HttpUsageSender(key: ref.watch(installKeyProvider));

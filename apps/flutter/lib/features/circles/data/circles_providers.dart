import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/circles/data/drift_circles_repository.dart';
import 'package:kinlines/features/circles/domain/circles_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'circles_providers.g.dart';

@Riverpod(keepAlive: true)
CirclesRepository circlesRepository(Ref ref) => DriftCirclesRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
);

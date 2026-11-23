import 'package:circles/core/database/database_providers.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/circles/data/drift_circles_repository.dart';
import 'package:circles/features/circles/domain/circles_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'circles_providers.g.dart';

@Riverpod(keepAlive: true)
CirclesRepository circlesRepository(Ref ref) => DriftCirclesRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
);

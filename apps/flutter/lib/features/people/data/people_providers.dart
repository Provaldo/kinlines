import 'package:circles/core/database/database_providers.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/people/data/drift_people_repository.dart';
import 'package:circles/features/people/domain/people_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'people_providers.g.dart';

@Riverpod(keepAlive: true)
PeopleRepository peopleRepository(Ref ref) => DriftPeopleRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
);

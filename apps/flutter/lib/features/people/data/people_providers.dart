import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/people/data/drift_people_repository.dart';
import 'package:kinlines/features/people/domain/people_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'people_providers.g.dart';

@Riverpod(keepAlive: true)
PeopleRepository peopleRepository(Ref ref) => DriftPeopleRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
);

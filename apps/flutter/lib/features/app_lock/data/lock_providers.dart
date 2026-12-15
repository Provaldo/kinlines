import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/features/app_lock/data/drift_lock_repository.dart';
import 'package:kinlines/features/app_lock/data/pin_hasher.dart';
import 'package:kinlines/features/app_lock/domain/lock_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lock_providers.g.dart';

@Riverpod(keepAlive: true)
LockRepository lockRepository(Ref ref) => DriftLockRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(secretStoreProvider),
  PinHasher(),
);

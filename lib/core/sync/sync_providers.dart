import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';

/// Phase 1 uses a single device-local scope. Phase 2 replaces this with
/// `userId_householdId` and swaps the database on login/logout.
const kDeviceLocalScope = 'device_local';

final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('Override in main/tests'),
);

final pendingOpsCountProvider = StreamProvider<int>(
  (ref) => ref.watch(appDatabaseProvider).watchPendingCount(),
);

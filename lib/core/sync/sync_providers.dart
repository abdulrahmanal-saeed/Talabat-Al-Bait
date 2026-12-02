import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../database/scoped_database.dart';

/// The active local database. Throws while the scoped database is still
/// opening; UI that can tolerate that should watch scopedDatabaseProvider
/// (or pendingOpsCountProvider) instead. Tests override this provider.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = ref.watch(scopedDatabaseProvider).value;
  if (db == null) {
    throw StateError('AppDatabase not ready yet');
  }
  return db;
});

final pendingOpsCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(scopedDatabaseProvider).value;
  return db?.watchPendingCount() ?? Stream<int>.value(0);
});

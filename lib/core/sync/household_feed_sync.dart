import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Realtime is a hint. Reconnect, resume and periodic polling also pull the feed.
void attachHouseholdFeedSync(
  Ref ref, {
  required SupabaseClient client,
  required String table,
  required String household,
  required Future<bool> Function() sync,
}) {
  Timer? refresh;
  void pull() {
    refresh?.cancel();
    refresh = Timer(const Duration(milliseconds: 500), () => unawaited(sync()));
  }

  final channel = client
      .channel('$table-$household')
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: table,
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'household_id',
          value: household,
        ),
        callback: (_) => pull(),
      );
  channel.subscribe((status, _) {
    if (status == RealtimeSubscribeStatus.subscribed) pull();
  });
  final polling = Timer.periodic(const Duration(seconds: 30), (_) => pull());
  final lifecycle = AppLifecycleListener(onResume: pull);
  final connectivity = Connectivity().onConnectivityChanged.listen((results) {
    if (results.any((result) => result != ConnectivityResult.none)) pull();
  });
  pull();
  ref.onDispose(() {
    refresh?.cancel();
    polling.cancel();
    lifecycle.dispose();
    unawaited(connectivity.cancel());
    unawaited(client.removeChannel(channel));
  });
}

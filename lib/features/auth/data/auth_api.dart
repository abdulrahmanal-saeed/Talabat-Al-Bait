import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/scoped_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../household/data/household_providers.dart';

abstract class AuthApi {
  String? get currentUserId;
  String? get currentUserEmail;
  Future<void> signInWithEmail({
    required String email,
    required String password,
  });

  /// Returns true when the sign-up produced an active session. False means
  /// the project requires email confirmation first.
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  });
  Future<void> signOut();
}

class SupabaseAuthApi implements AuthApi {
  SupabaseAuthApi(this._client, this._ref);
  final SupabaseClient _client;
  final Ref _ref;

  @override
  String? get currentUserId => _client.auth.currentUser?.id;
  @override
  String? get currentUserEmail => _client.auth.currentUser?.email;

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
    } on AuthException catch (e) {
      throw BackendFailure(
        e.message.contains('Invalid login credentials')
            ? 'invalid_credentials'
            : 'unknown',
      );
    } on SocketException {
      throw const NetworkFailure();
    }
  }

  @override
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final res = await _client.auth.signUp(
        email: email,
        password: password,
        data: {'display_name': displayName},
      );
      return res.session != null;
    } on AuthException catch (e) {
      throw BackendFailure(
        e.message.contains('already registered') ? 'email_in_use' : 'unknown',
      );
    } on SocketException {
      throw const NetworkFailure();
    }
  }

  /// Signs out and wipes the account-scoped local database file
  /// (PHASE0_AMENDMENTS.md section 3).
  @override
  Future<void> signOut() async {
    final scope = dbScopeFor(
      userId: _client.auth.currentUser?.id,
      householdId: _ref.read(activeHouseholdIdProvider),
    );
    final actor = currentUserId;
    final notifications = _ref.read(notificationServiceProvider);
    if (actor != null) {
      await notifications.suspendDelivery((id) async {
        await _client.rpc<void>(
          'release_notification_installation',
          params: {'p_actor': actor, 'p_fid': id},
        );
      });
    }
    try {
      await _client.auth.signOut();
    } catch (_) {
      notifications.resumeDelivery();
      rethrow;
    }
    _ref.invalidate(membershipProvider);
    if (scope != kDeviceLocalScope) {
      await wipeScopedDatabase(scope);
    }
  }
}

/// Null when the build has no backend credentials.
final authApiProvider = Provider<AuthApi?>((ref) {
  if (!ref.watch(backendEnabledProvider)) return null;
  return SupabaseAuthApi(ref.watch(supabaseClientProvider), ref);
});

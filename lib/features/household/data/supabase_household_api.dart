import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import 'household_api.dart';

/// Maps PostgrestException messages to the stable codes the UI localizes.
/// The SQL functions raise with these exact messages.
BackendFailure mapPostgrestError(PostgrestException e) {
  const known = {
    'invalid_or_expired_code',
    'rate_limited',
    'already_in_household',
    'forbidden',
    'not_in_household',
    'not_authenticated',
    'owner_must_remove_members_first',
    'owner_not_removable',
    'use_leave_household',
  };
  for (final code in known) {
    if (e.message.contains(code)) return BackendFailure(code);
  }
  return const BackendFailure('unknown');
}

class SupabaseHouseholdApi implements HouseholdApi {
  SupabaseHouseholdApi(this._client);
  final SupabaseClient _client;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on PostgrestException catch (e) {
      throw mapPostgrestError(e);
    } on SocketException {
      throw const NetworkFailure();
    }
  }

  @override
  Future<HouseholdInfo?> fetchMyHousehold() => _guard(() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    final row = await _client
        .from('household_members')
        .select('household_id, role, households(name, currency, timezone)')
        .eq('user_id', uid)
        .maybeSingle();
    if (row == null) return null;
    final h = row['households'] as Map<String, dynamic>;
    return HouseholdInfo(
      id: row['household_id'] as String,
      name: h['name'] as String,
      currency: h['currency'] as String,
      timezone: h['timezone'] as String,
      role: row['role'] as String,
    );
  });

  @override
  Future<List<HouseholdMember>> fetchMembers(String householdId) =>
      _guard(() async {
        final uid = _client.auth.currentUser?.id;
        final rows = await _client
            .from('household_members')
            .select('user_id, role, profiles(display_name)')
            .eq('household_id', householdId);
        return [
          for (final r in rows)
            HouseholdMember(
              userId: r['user_id'] as String,
              displayName:
                  (r['profiles'] as Map<String, dynamic>?)?['display_name']
                      as String? ??
                  '',
              role: r['role'] as String,
              isMe: r['user_id'] == uid,
            ),
        ];
      });

  @override
  Future<List<HouseholdInvitation>> fetchInvitations(String householdId) =>
      _guard(() async {
        final rows = await _client
            .from('household_invitations')
            .select('id, expires_at, revoked_at, accepted_at')
            .eq('household_id', householdId)
            .order('created_at');
        return [
          for (final r in rows)
            HouseholdInvitation(
              id: r['id'] as String,
              expiresAt: DateTime.parse(r['expires_at'] as String),
              revoked: r['revoked_at'] != null,
              accepted: r['accepted_at'] != null,
            ),
        ];
      });

  @override
  Future<String> createHousehold(String name) => _guard(
    () async =>
        await _client.rpc('create_household', params: {'p_name': name})
            as String,
  );

  @override
  Future<String> createInvitation(String householdId) => _guard(
    () async => await _client.rpc(
      'create_invitation',
      params: {'p_household': householdId},
    ) as String,
  );

  @override
  Future<void> revokeInvitation(String householdId, String invitationId) =>
      _guard(
        () => _client.rpc(
          'revoke_invitation',
          params: {'p_household': householdId, 'p_invitation': invitationId},
        ),
      );

  /// accept_invitation returns one row: (household_id, null) on success or
  /// (null, 'invalid_or_expired_code') for a bad code. Returning instead of
  /// raising keeps the failed-attempt audit row committed (rate limiting).
  @override
  Future<String> acceptInvitation(String code) => _guard(() async {
    final rows = await _client.rpc(
      'accept_invitation',
      params: {'p_code': code},
    ) as List;
    final row = rows.first as Map<String, dynamic>;
    final error = row['error'] as String?;
    if (error != null) throw BackendFailure(error);
    return row['household_id'] as String;
  });

  @override
  Future<void> removeMember(String householdId, String userId) => _guard(
    () => _client.rpc(
      'remove_member',
      params: {'p_household': householdId, 'p_user': userId},
    ),
  );

  @override
  Future<void> setMemberRole(String householdId, String userId, String role) =>
      _guard(
        () => _client.rpc(
          'set_member_role',
          params: {
            'p_household': householdId,
            'p_user': userId,
            'p_role': role,
          },
        ),
      );

  @override
  Future<void> leaveHousehold() => _guard(() => _client.rpc('leave_household'));

  @override
  Future<void> registerDeviceToken(String token, String platform) => _guard(
    () => _client.rpc(
      'register_device_token',
      params: {'p_token': token, 'p_platform': platform},
    ),
  );
}

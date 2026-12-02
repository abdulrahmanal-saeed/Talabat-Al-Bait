/// Backend contract for household identity. Implemented by
/// SupabaseHouseholdApi; faked in tests.
abstract class HouseholdApi {
  /// The caller's household (single-household rule), or null when the user
  /// has not created/joined one yet.
  Future<HouseholdInfo?> fetchMyHousehold();
  Future<List<HouseholdMember>> fetchMembers(String householdId);
  Future<List<HouseholdInvitation>> fetchInvitations(String householdId);

  /// Returns the new household id.
  Future<String> createHousehold(String name);

  /// Returns the plaintext invitation code, shown once.
  Future<String> createInvitation(String householdId);
  Future<void> revokeInvitation(String householdId, String invitationId);

  /// Returns the joined household id. Throws BackendFailure with code
  /// invalid_or_expired_code | rate_limited | already_in_household.
  Future<String> acceptInvitation(String code);

  Future<void> removeMember(String householdId, String userId);
  Future<void> setMemberRole(String householdId, String userId, String role);
  Future<void> leaveHousehold();

  /// Upserts this device's FCM token (server RPC register_device_token).
  Future<void> registerDeviceToken(String token, String platform);
}

class HouseholdInfo {
  const HouseholdInfo({
    required this.id,
    required this.name,
    required this.currency,
    required this.timezone,
    required this.role,
  });
  final String id;
  final String name;
  final String currency;
  final String timezone;
  final String role; // owner | admin | member
}

class HouseholdMember {
  const HouseholdMember({
    required this.userId,
    required this.displayName,
    required this.role,
    required this.isMe,
  });
  final String userId;
  final String displayName;
  final String role;
  final bool isMe;
}

class HouseholdInvitation {
  const HouseholdInvitation({
    required this.id,
    required this.expiresAt,
    required this.revoked,
    required this.accepted,
  });
  final String id;
  final DateTime expiresAt;
  final bool revoked;
  final bool accepted;

  bool get isActive =>
      !revoked && !accepted && expiresAt.isAfter(DateTime.now());
}

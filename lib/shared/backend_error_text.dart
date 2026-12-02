import '../core/errors/app_failure.dart';
import '../l10n/app_localizations.dart';

/// Maps a thrown failure to a localized, user-safe message.
String backendErrorText(AppLocalizations l, Object error) {
  final code = error is AppFailure ? error.code : 'unknown';
  return switch (code) {
    'network' => l.errorNetwork,
    'invalid_credentials' => l.errorInvalidCredentials,
    'email_in_use' => l.errorEmailInUse,
    'invalid_or_expired_code' => l.errorInvalidCode,
    'rate_limited' => l.errorRateLimited,
    'already_in_household' => l.errorAlreadyInHousehold,
    'forbidden' => l.errorForbidden,
    'owner_must_remove_members_first' => l.errorOwnerMustRemoveMembers,
    _ => l.errorGeneric,
  };
}

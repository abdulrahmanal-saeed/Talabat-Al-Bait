/// Typed failures so UI never shows raw exceptions.
sealed class AppFailure implements Exception {
  const AppFailure(this.code);
  final String code;
  @override
  String toString() => 'AppFailure($code)';
}

class NetworkFailure extends AppFailure {
  const NetworkFailure() : super('network');
}

class StorageFailure extends AppFailure {
  const StorageFailure() : super('storage');
}

class ValidationFailure extends AppFailure {
  const ValidationFailure(super.code);
}

class UnknownFailure extends AppFailure {
  const UnknownFailure() : super('unknown');
}

/// Maps any thrown object to an [AppFailure] without leaking its message.
AppFailure toFailure(Object error) =>
    error is AppFailure ? error : const UnknownFailure();

/// A failure returned by the backend (auth or data API). `code` is a stable
/// snake_case identifier the UI maps to a localized message.
class BackendFailure extends AppFailure {
  const BackendFailure(super.code);
}

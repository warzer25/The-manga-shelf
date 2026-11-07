/// A user-facing failure. Sealed — every subtype is known at compile time,
/// so screens can switch exhaustively.
///
/// **Domain type, not data type.** Even though these failures originate
/// from HTTP calls, the categories (offline, timeout, rate-limit, ...) are
/// language-independent concepts. The Data layer translates HTTP-specific
/// signals (SocketException, status codes) into these; Presentation never
/// sees a `DioException` or an HTTP status.
///
/// Each failure carries:
///   - [message] — technical detail for logs and debugging
///   - [userMessage] — human-readable copy for the UI
///   - [canRetry] — whether "Retry" makes sense for this failure
sealed class AppFailure implements Exception {
  const AppFailure(this.message);
  final String message;

  String get userMessage;
  bool get canRetry;

  @override
  String toString() => message;
}

/// No network, or DNS couldn't resolve the host.
///
/// Retrying without a network will just fail again, so [canRetry] is false
/// — the UI should instead direct the user to Library/Downloads.
class OfflineFailure extends AppFailure {
  const OfflineFailure(super.message);

  @override
  String get userMessage =>
      "You're offline. Your Library and Downloads still work.";

  @override
  bool get canRetry => false;
}

/// Network is up, but the server took too long to respond.
class TimeoutFailure extends AppFailure {
  const TimeoutFailure(super.message);

  @override
  String get userMessage =>
      'The server took too long to respond. Check your connection and try again.';

  @override
  bool get canRetry => true;
}

/// Server or upstream hit a rate limit (HTTP 429).
class RateLimitFailure extends AppFailure {
  const RateLimitFailure(super.message);

  @override
  String get userMessage =>
      'Too many requests right now. Wait a minute, then try again.';

  @override
  bool get canRetry => true;
}

/// Resource not found (HTTP 404). Retrying won't help.
class NotFoundFailure extends AppFailure {
  const NotFoundFailure(super.message);

  @override
  String get userMessage =>
      "This content doesn't exist anymore. It may have been removed.";

  @override
  bool get canRetry => false;
}

/// Server error (HTTP 5xx). Usually transient.
class ServerFailure extends AppFailure {
  const ServerFailure(super.message);

  @override
  String get userMessage =>
      'Something went wrong on the server. Try again in a moment.';

  @override
  bool get canRetry => true;
}

/// Client-side error (HTTP 4xx, not 404/429) — usually a bad request.
class BadRequestFailure extends AppFailure {
  const BadRequestFailure(super.message);

  @override
  String get userMessage => 'The request was invalid. This may be a bug.';

  @override
  bool get canRetry => false;
}

/// Anything else — unexpected parsing, unknown exceptions.
class UnknownFailure extends AppFailure {
  const UnknownFailure(super.message);

  @override
  String get userMessage => 'Something went wrong. Please try again.';

  @override
  bool get canRetry => true;
}
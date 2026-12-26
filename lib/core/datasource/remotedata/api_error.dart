import 'package:travibe/l10n/l10n.dart';

class ApiError {
  final String message;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;

  /// The request never reached the server (offline, DNS, connect timeout).
  final bool isConnectionError;

  /// Connect/send/receive timed out; the request outcome is unknown.
  final bool isTimeout;

  /// `Retry-After` of a 429, when the server sent whole seconds.
  final Duration? retryAfter;

  ApiError({
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
    this.isConnectionError = false,
    this.isTimeout = false,
    this.retryAfter,
  });

  /// Shown when there is no user-facing message to show.
  static String get fallbackMessage => L10n.current.errorGeneric;

  /// The text to show a user for [error]: the server's message for an
  /// [ApiError], otherwise [fallbackMessage]. Never exposes `toString()`.
  static String messageOf(Object? error) {
    if (error is! ApiError) return fallbackMessage;
    final text = error.message.trim();
    if (text.isEmpty || text.contains('ApiError{')) return fallbackMessage;
    return text;
  }

  /// For logs only; UI uses [message] or [messageOf].
  @override
  String toString() => 'ApiError{message: $message}';
}

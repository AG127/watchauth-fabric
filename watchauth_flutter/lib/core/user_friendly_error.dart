/// Converts technical exceptions/status codes into messages a non-technical user can understand.
abstract final class UserFriendlyError {
  UserFriendlyError._();

  static String from({
    required String operation,
    int? statusCode,
    String? backendMessage,
    Object? exception,
  }) {
    final msg = (backendMessage ?? '').trim();

    if (statusCode == 401) {
      return 'Invalid credentials';
    }

    if (statusCode == 403) {
      return 'You don’t have permission to do that with this account.';
    }

    if (statusCode != null && statusCode >= 500) {
      if (msg.isNotEmpty) {
        return msg;
      }
      return 'Server error';
    }

    final e = exception?.toString().toLowerCase() ?? '';
    if (e.contains('socketexception') ||
        e.contains('clientexception') ||
        e.contains('failed to fetch') ||
        e.contains('connection') ||
        e.contains('timed out') ||
        e.contains('timeoutexception') ||
        e.contains('failed host lookup') ||
        e.contains('network is unreachable') ||
        e.contains('connection refused') ||
        e.contains('connection reset') ||
        e.contains('handshakeexception') ||
        e.contains('certificate')) {
      return 'Unable to connect';
    }

    if (msg.isNotEmpty) {
      return msg;
    }

    if (exception != null) {
      return 'Could not $operation: $exception';
    }

    return 'Something went wrong while trying to $operation. Please try again.';
  }
}


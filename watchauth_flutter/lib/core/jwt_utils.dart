import 'dart:convert';

abstract final class JwtUtils {
  JwtUtils._();

  static Map<String, dynamic>? tryDecodePayload(String jwt) {
    final parts = jwt.split('.');
    if (parts.length != 3) return null;
    final payload = parts[1];
    try {
      final normalized = base64Url.normalize(payload);
      final bytes = base64Url.decode(normalized);
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  static String? claimString(String jwt, String key) {
    final p = tryDecodePayload(jwt);
    final v = p?[key];
    if (v is String && v.trim().isNotEmpty) return v;
    return null;
  }
}


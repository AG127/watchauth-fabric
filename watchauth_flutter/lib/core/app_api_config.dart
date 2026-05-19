import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Backend base URL (no trailing slash, no `/api` path).
///
/// **Compile-time:** `flutter run --dart-define=API_BASE_URL=...`
///
/// **Runtime (saved on device):** set on the login screen — overrides compile-time
/// default until cleared (persists across app restarts). Use for ngrok URLs.
abstract final class AppApiConfig {
  AppApiConfig._();

  static const String _prefsKey = 'api_server_base_url';

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  /// In-memory copy of persisted override (loaded in [initialize]).
  static String? _persistedOverride;

  /// Call once at startup (see [main]).
  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_prefsKey)?.trim();
    _persistedOverride = (stored != null && stored.isNotEmpty) ? stored : null;
  }

  /// Text to show in the login "API URL" field (saved value or empty = use default).
  static String get serverUrlFieldText => _persistedOverride ?? '';

  /// Origin that will be used if the login field contains [fieldText] (not persisted).
  static String previewOriginForField(String fieldText) {
    final trimmed = fieldText.trim();
    if (trimmed.isEmpty) {
      return _originForRaw(_effectiveRawUrlWhenFieldEmpty());
    }
    final normalized = _normalizeUserServerBase(trimmed);
    if (normalized == null) return '(invalid URL)';
    return _originForRaw(normalized);
  }

  static String _effectiveRawUrlWhenFieldEmpty() {
    final raw = baseUrl.trim();
    if (raw.isEmpty) return 'http://localhost:8080';
    return raw;
  }

  static String _originForRaw(String raw) {
    final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    var effective = raw;
    if (isAndroid) {
      final u = Uri.tryParse(raw);
      if (u != null) {
        final host = u.host.toLowerCase();
        if (host == 'localhost' || host == '127.0.0.1') {
          effective = u.replace(host: '10.0.2.2').toString();
        }
      }
    }
    final u = Uri.tryParse(effective);
    if (u == null) return effective;
    return u.origin;
  }

  /// Human-readable default from `--dart-define` (for hint text).
  static String get compiledDefaultLabel => baseUrl.trim().isEmpty ? 'http://localhost:8080' : baseUrl.trim();

  /// Apply URL from the login field before calling the API. Empty string clears override.
  /// Returns `false` if the text is non-empty but not a valid `http`/`https` origin.
  static Future<bool> applyServerUrlOverride(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      _persistedOverride = null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
      return true;
    }
    final normalized = _normalizeUserServerBase(trimmed);
    if (normalized == null) {
      return false;
    }
    _persistedOverride = normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, normalized);
    return true;
  }

  /// Raw URL before Android localhost rewriting: persisted override wins over compile-time.
  static String get _effectiveRawUrl {
    if (_persistedOverride != null && _persistedOverride!.isNotEmpty) {
      return _persistedOverride!;
    }
    final raw = baseUrl.trim();
    if (raw.isEmpty) return 'http://localhost:8080';
    return raw;
  }

  /// Normalize user input to `scheme://host:port` (no path).
  static String? _normalizeUserServerBase(String input) {
    var s = input.trim();
    if (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    if (!s.contains('://')) {
      final hostPart = s.split('/').first.split(':').first;
      final scheme = _isPrivateLanHost(hostPart) ? 'http' : 'https';
      s = '$scheme://$s';
    }
    final u = Uri.tryParse(s);
    if (u == null || !u.hasScheme) return null;
    if (u.scheme != 'http' && u.scheme != 'https') return null;
    if (u.host.isEmpty) return null;
    final scheme = _isPrivateLanHost(u.host) ? 'http' : u.scheme;
    final origin = u.hasPort ? '$scheme://${u.host}:${u.port}' : '$scheme://${u.host}';
    return origin;
  }

  static String get _platformAwareBaseUrl {
    final raw = _effectiveRawUrl;

    // Android emulator cannot reach host machine via localhost.
    // 10.0.2.2 is a special alias to the host loopback.
    //
    // Important: if the user typed a runtime override on the login screen,
    // preserve it exactly. Physical devices commonly use adb reverse with
    // 127.0.0.1/localhost, and rewriting that to 10.0.2.2 breaks connectivity.
    if (_persistedOverride != null && _persistedOverride!.isNotEmpty) {
      return raw;
    }

    final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    if (!isAndroid) return raw;

    final u = Uri.tryParse(raw);
    if (u == null) return raw;
    final host = u.host.toLowerCase();
    if (host == 'localhost' || host == '127.0.0.1') {
      return u.replace(host: '10.0.2.2').toString();
    }
    return raw;
  }

  static String get origin {
    final b = _platformAwareBaseUrl;
    final u = Uri.tryParse(b);
    if (u == null) {
      final trimmed = b.trim();
      if (trimmed.endsWith('/')) return trimmed.substring(0, trimmed.length - 1);
      return trimmed;
    }
    return u.origin;
  }

  static Uri uri(String pathAndQuery) {
    final p = pathAndQuery.startsWith('/') ? pathAndQuery : '/$pathAndQuery';
    return Uri.parse('$origin$p');
  }

  /// Private RFC1918 / link-local — use http for hotspot and Wi‑Fi LAN demos.
  static bool _isPrivateLanHost(String host) {
    final h = host.toLowerCase();
    if (h == 'localhost' || h == '127.0.0.1' || h == '10.0.2.2') return true;
    final parts = host.split('.');
    if (parts.length != 4) return false;
    final nums = <int>[];
    for (final p in parts) {
      final n = int.tryParse(p);
      if (n == null || n < 0 || n > 255) return false;
      nums.add(n);
    }
    if (nums[0] == 10) return true;
    if (nums[0] == 172 && nums[1] >= 16 && nums[1] <= 31) return true;
    if (nums[0] == 192 && nums[1] == 168) return true;
    if (nums[0] == 169 && nums[1] == 254) return true;
    return false;
  }
}

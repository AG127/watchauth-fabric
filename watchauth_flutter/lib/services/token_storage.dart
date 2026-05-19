import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Stores JWT access/refresh tokens.
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  String? _memAccess;
  String? _memRefresh;

  static const _kAccess = 'jwt_access';
  static const _kRefresh = 'jwt_refresh';

  Future<String?> readAccessToken() async {
    final mem = _memAccess;
    if (mem != null && mem.isNotEmpty) return mem;
    try {
      return await _storage.read(key: _kAccess);
    } on PlatformException catch (e, st) {
      // On macOS without keychain entitlements we may see -34018.
      // Ignore and behave as "no token stored" while logging for developers.
      if (kDebugMode) {
        // ignore: avoid_print
        print('TokenStorage.readAccessToken error: $e\n$st');
      }
      return null;
    }
  }

  Future<String?> readRefreshToken() async {
    final mem = _memRefresh;
    if (mem != null && mem.isNotEmpty) return mem;
    try {
      return await _storage.read(key: _kRefresh);
    } on PlatformException catch (e, st) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('TokenStorage.readRefreshToken error: $e\n$st');
      }
      return null;
    }
  }

  Future<void> writeTokens({required String access, String? refresh}) async {
    _memAccess = access;
    if (refresh != null) _memRefresh = refresh;
    try {
      await _storage.write(key: _kAccess, value: access);
      if (refresh != null) {
        await _storage.write(key: _kRefresh, value: refresh);
      }
    } on PlatformException catch (e, st) {
      // If secure storage fails (e.g. missing macOS keychain entitlement),
      // we log and continue so the app still works for this session.
      if (kDebugMode) {
        // ignore: avoid_print
        print('TokenStorage.writeTokens error: $e\n$st');
      }
    }
  }

  Future<void> clear() async {
    _memAccess = null;
    _memRefresh = null;
    try {
      await _storage.delete(key: _kAccess);
      await _storage.delete(key: _kRefresh);
    } on PlatformException catch (e, st) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('TokenStorage.clear error: $e\n$st');
      }
    }
  }
}


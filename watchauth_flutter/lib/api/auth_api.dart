import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/user_friendly_error.dart';
import '../models/auth_tokens.dart';
import '../services/api_client.dart';
import '../services/token_storage.dart';
import 'api_exception.dart';

class AuthApi {
  AuthApi._(this._client, this._storage);

  factory AuthApi({ApiClient? client, TokenStorage? storage}) {
    final s = storage ?? TokenStorage();
    return AuthApi._(client ?? ApiClient(tokenStorage: s), s);
  }

  final ApiClient _client;
  final TokenStorage _storage;

  Future<AuthTokens> login({required String username, required String password}) async {
    if (kDebugMode) {
      // ignore: avoid_print
      print('LOGIN STARTED (AuthApi.login)');
    }
    // Avoid using stale tokens if secure storage write fails.
    await _storage.clear();
    http.Response res;
    try {
      res = await _client.postAnonymous('/api/auth/login', body: {
        'username': username,
        'password': password,
      });
    } catch (e, st) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('EXCEPTION: $e');
        // ignore: avoid_print
        print('STACK: $st');
      }
      // `package:http` uses ClientException (not SocketException) for most failures — without this,
      // UserFriendlyError fell through to the generic "Something went wrong while trying to log in".
      if (e is TimeoutException) {
        throw ApiException('Unable to connect (timed out)');
      }
      if (e is http.ClientException) {
        throw ApiException('Unable to connect: ${e.message}');
      }
      throw ApiException(
        UserFriendlyError.from(operation: 'log in', exception: e),
      );
    }

    if (kDebugMode) {
      // ignore: avoid_print
      print('STATUS CODE: ${res.statusCode}');
      // Avoid printing full bodies in production; can contain sensitive details.
      // ignore: avoid_print
      print('RESPONSE BODY length: ${res.body.length}');
    }

    if (res.statusCode == 401) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('LOGIN FAILED');
        // ignore: avoid_print
        print('ERROR RESPONSE length: ${res.body.length}');
      }
      throw ApiException(
        'Invalid credentials',
        statusCode: res.statusCode,
        body: res.body,
      );
    }

    if (res.statusCode >= 500) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('LOGIN FAILED');
        // ignore: avoid_print
        print('ERROR RESPONSE length: ${res.body.length}');
      }
      throw ApiException(
        'Server error',
        statusCode: res.statusCode,
        body: res.body,
      );
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('LOGIN FAILED');
        // ignore: avoid_print
        print('ERROR RESPONSE length: ${res.body.length}');
      }
      final backend = _message(res.body);
      throw ApiException(
        backend ?? 'Login failed (HTTP ${res.statusCode})',
        statusCode: res.statusCode,
        body: res.body,
      );
    }

    Object? decoded;
    try {
      decoded = jsonDecode(res.body);
    } catch (e, st) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('JSON PARSE ERROR: $e');
        // ignore: avoid_print
        print('$st');
      }
      throw ApiException(
        'Invalid JSON from server after login. See console for details.',
        statusCode: res.statusCode,
        body: res.body,
      );
    }

    if (decoded is! Map) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('LOGIN FAILED: response JSON is not an object');
      }
      throw ApiException(
        'Unexpected server response shape (expected a JSON object).',
        statusCode: res.statusCode,
        body: res.body,
      );
    }

    final map = Map<String, dynamic>.from(decoded);
    final tokens = AuthTokens.tryParse(map);
    if (tokens == null) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('LOGIN FAILED: missing accessToken/refreshToken in body keys: ${map.keys.toList()}');
      }
      throw ApiException(
        'Login succeeded but tokens were missing or invalid. Check console for response keys.',
        statusCode: res.statusCode,
        body: res.body,
      );
    }

    if (kDebugMode) {
      // ignore: avoid_print
      print('LOGIN SUCCESS (tokens parsed and stored)');
    }
    await _storage.writeTokens(access: tokens.accessToken, refresh: tokens.refreshToken);
    return tokens;
  }

  Future<void> logout() => _storage.clear();

  String? _message(String body) {
    try {
      final j = jsonDecode(body);
      if (j is Map) {
        for (final key in ['message', 'error', 'detail', 'errorMessage', 'msg']) {
          final v = j[key];
          if (v is String && v.trim().isNotEmpty) return v.trim();
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print('Could not parse error body as JSON: $e');
    }
    return null;
  }
}


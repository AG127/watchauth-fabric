import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

import '../core/app_api_config.dart';
import 'token_storage.dart';

/// HTTP client: JSON + `Authorization: Bearer` + one refresh attempt on 401.
class ApiClient {
  ApiClient({TokenStorage? tokenStorage}) : _tokens = tokenStorage ?? TokenStorage();

  final TokenStorage _tokens;
  final http.Client _http = http.Client();

  /// Prevents indefinite loading when the server is unreachable (no default timeout in `package:http`).
  static const Duration _requestTimeout = Duration(seconds: 30);

  Future<http.Response> _withTimeout(Future<http.Response> future) =>
      future.timeout(_requestTimeout);

  Future<Map<String, String>> _headers({bool withAuth = true}) async {
    final h = <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
    };
    if (withAuth) {
      final t = await _tokens.readAccessToken();
      if (t != null && t.isNotEmpty) {
        h['Authorization'] = 'Bearer $t';
      }
    }
    return h;
  }

  Future<bool> _tryRefresh() async {
    final refresh = await _tokens.readRefreshToken();
    if (refresh == null || refresh.isEmpty) return false;
    final uri = AppApiConfig.uri('/api/auth/refresh');
    final res = await _withTimeout(_http.post(
      uri,
      headers: await _headers(withAuth: false),
      body: jsonEncode({'refreshToken': refresh}),
    ));
    if (res.statusCode < 200 || res.statusCode >= 300) return false;
    final j = jsonDecode(res.body);
    if (j is! Map) return false;
    final access = j['accessToken'];
    final newRefresh = j['refreshToken'];
    if (access is! String || access.isEmpty) return false;
    await _tokens.writeTokens(
      access: access,
      refresh: (newRefresh is String && newRefresh.isNotEmpty) ? newRefresh : refresh,
    );
    return true;
  }

  Future<http.Response> _send(Future<http.Response> Function() send) async {
    var r = await send();
    if (r.statusCode == 401) {
      if (await _tryRefresh()) {
        r = await send();
      }
    }
    return r;
  }

  Future<http.Response> postAnonymous(String path, {Map<String, dynamic>? body}) async {
    final uri = AppApiConfig.uri(path);
    // Debug only: shows exact URL (helps catch /api/api mistakes and localhost on Android).
    if (kDebugMode) {
      // ignore: avoid_print
      print('ApiClient.postAnonymous -> $uri');
    }
    return _withTimeout(_http.post(
      uri,
      headers: await _headers(withAuth: false),
      body: body == null ? null : jsonEncode(body),
    ));
  }

  Future<http.Response> get(String path, {Map<String, String>? query}) {
    return _send(() async {
      var uri = AppApiConfig.uri(path);
      if (query != null && query.isNotEmpty) {
        uri = uri.replace(queryParameters: {...uri.queryParameters, ...query});
      }
      return _withTimeout(_http.get(uri, headers: await _headers()));
    });
  }

  Future<http.Response> post(String path, {Map<String, dynamic>? body}) {
    return _send(() async {
      final uri = AppApiConfig.uri(path);
      if (kDebugMode) {
        // ignore: avoid_print
        print('ApiClient.post -> $uri');
      }
      return _withTimeout(_http.post(
        uri,
        headers: await _headers(),
        body: body == null ? null : jsonEncode(body),
      ));
    });
  }

  void close() => _http.close();
}


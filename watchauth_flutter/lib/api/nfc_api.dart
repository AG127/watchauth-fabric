import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/user_friendly_error.dart';
import '../models/nfc_write_api_result.dart';
import '../models/nfc_verify_api_result.dart';
import '../services/api_client.dart';
import 'api_exception.dart';

class NfcApi {
  NfcApi({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<Map<String, dynamic>> verifyTap({
    required String watchId,
    required String nfcResponse,
    required int readCounter,
    String deviceContext = '',
    String approxLocation = '',
  }) async {
    http.Response res;
    try {
      res = await _client.post('/api/verify-tap', body: {
        'watchId': watchId,
        'nfcResponse': nfcResponse,
        'readCounter': readCounter,
        'deviceContext': deviceContext,
        'approxLocation': approxLocation,
      });
    } catch (e) {
      throw ApiException(UserFriendlyError.from(operation: 'verify the NFC tap', exception: e));
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        UserFriendlyError.from(operation: 'verify the NFC tap', statusCode: res.statusCode),
        statusCode: res.statusCode,
        body: res.body,
      );
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) throw ApiException('Unexpected server response. Please try again.');
    return Map<String, dynamic>.from(decoded);
  }

  /// Tag-based verification (new endpoint). Does not replace [verifyTap].
  Future<NfcVerifyApiResult> verifyNfcTag({
    required String tagId,
    required String userRole,
  }) async {
    http.Response res;
    try {
      res = await _client.post('/api/nfc/verify', body: {
        'tagId': tagId,
        'userRole': userRole,
      });
    } catch (e) {
      throw ApiException(UserFriendlyError.from(operation: 'verify the NFC tag', exception: e));
    }
    if (kDebugMode) {
      // ignore: avoid_print
      print('NfcApi.verifyNfcTag status=${res.statusCode} bodyLen=${res.body.length}');
    }
    if (res.statusCode == 403) {
      throw ApiException('Access Denied', statusCode: 403, body: res.body);
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        UserFriendlyError.from(operation: 'verify the NFC tag', statusCode: res.statusCode, backendMessage: res.body),
        statusCode: res.statusCode,
        body: res.body,
      );
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) throw ApiException('Unexpected server response. Please try again.');
    return NfcVerifyApiResult.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<NfcWriteApiResult> prepareOrRegisterWrite({
    required String watchId,
    required String userRole,
    String? tagId,
    String? payload,
  }) async {
    http.Response res;
    try {
      res = await _client.post('/api/nfc/write', body: {
        'watchId': watchId,
        'userRole': userRole,
        'tagId': tagId ?? '',
        'payload': payload ?? '',
      });
    } catch (e) {
      throw ApiException(UserFriendlyError.from(operation: 'prepare the NFC write', exception: e));
    }
    if (res.statusCode == 403) {
      throw ApiException('Access Denied', statusCode: 403, body: res.body);
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        UserFriendlyError.from(operation: 'prepare the NFC write', statusCode: res.statusCode, backendMessage: res.body),
        statusCode: res.statusCode,
        body: res.body,
      );
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) throw ApiException('Unexpected server response. Please try again.');
    return NfcWriteApiResult.fromJson(Map<String, dynamic>.from(decoded));
  }
}


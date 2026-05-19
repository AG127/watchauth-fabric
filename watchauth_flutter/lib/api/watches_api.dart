import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/user_friendly_error.dart';
import '../models/watch_summary.dart';
import '../services/api_client.dart';
import 'api_exception.dart';

class WatchesApi {
  WatchesApi({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  static String? _errorMessageFromBody(String body) {
    final raw = body.trim();
    if (raw.isEmpty) return null;
    try {
      final j = jsonDecode(raw);
      if (j is Map) {
        for (final key in ['message', 'detail', 'title']) {
          final v = j[key];
          if (v is String && v.trim().isNotEmpty) return v.trim();
        }
      }
    } catch (_) {
      if (raw.length <= 400 && !raw.startsWith('<')) return raw;
    }
    return null;
  }

  /// Short, actionable copy for mint failures (SnackBar-friendly when possible).
  static String _mintUserMessage(int statusCode, String? backendMsg) {
    final m = (backendMsg ?? '').toLowerCase();
    if (m.contains('serial already') || m.contains('duplicate_serial')) {
      return 'This serial number is already on the ledger. Use a different serial.';
    }
    if (m.contains('endorsement') || m.contains('aborted')) {
      return "Blockchain write failed (endorsement). On PC redeploy: network.ps1 deployCC ... -ccep OR('Org1MSP.peer','Org2MSP.peer')";
    }
    if (backendMsg != null && backendMsg.trim().isNotEmpty) {
      return backendMsg.trim();
    }
    if (statusCode == 502) {
      return 'Could not reach Hyperledger Fabric (bad gateway). Is the test network up and watchauth chaincode deployed?';
    }
    return UserFriendlyError.from(operation: 'mint a watch', statusCode: statusCode);
  }

  static String _sellUserMessage(int statusCode, String? backendMsg) {
    final m = (backendMsg ?? '').toLowerCase();
    if (m.contains('actingas must match') || m.contains('unauthorized')) {
      return 'Acting as must match the watch owner shown on this screen.';
    }
    if (m.contains('cannot sell while delivery') || m.contains('transfer is pending')) {
      return 'Complete the incoming transfer first (confirm receiver), then sell.';
    }
    if (m.contains('already sold')) {
      return 'This watch is already marked sold.';
    }
    if (backendMsg != null && backendMsg.trim().isNotEmpty && !m.contains('aborted: failed to endorse')) {
      return backendMsg.trim();
    }
    if (statusCode == 502) {
      return 'Blockchain rejected the sale. Check owner and that no transfer is still pending.';
    }
    return UserFriendlyError.from(operation: 'sell the watch', statusCode: statusCode);
  }

  Future<List<WatchSummary>> list() async {
    http.Response res;
    try {
      res = await _client.get('/api/watches');
    } catch (e) {
      throw ApiException(UserFriendlyError.from(operation: 'load watches', exception: e));
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        UserFriendlyError.from(operation: 'load watches', statusCode: res.statusCode),
        statusCode: res.statusCode,
        body: res.body,
      );
    }

    final decoded = jsonDecode(res.body);
    if (decoded is! List) {
      throw ApiException('Unexpected server response. Please try again.');
    }
    return decoded
        .whereType<Map>()
        .map((m) => WatchSummary.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  Future<List<WatchSummary>> mine() async {
    http.Response res;
    try {
      res = await _client.get('/api/watches/mine');
    } catch (e) {
      throw ApiException(UserFriendlyError.from(operation: 'load watches', exception: e));
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        UserFriendlyError.from(operation: 'load watches', statusCode: res.statusCode),
        statusCode: res.statusCode,
        body: res.body,
      );
    }

    final decoded = jsonDecode(res.body);
    if (decoded is! List) {
      throw ApiException('Unexpected server response. Please try again.');
    }
    return decoded
        .whereType<Map>()
        .map((m) => WatchSummary.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  Future<Map<String, dynamic>> mint({
    required String serialNo,
    required String model,
    required String nfcHash,
  }) async {
    http.Response res;
    try {
      res = await _client.post('/api/watches/mint', body: {
        'serialNo': serialNo,
        'model': model,
        'nfcHash': nfcHash,
      });
    } catch (e) {
      throw ApiException(UserFriendlyError.from(operation: 'mint a watch', exception: e));
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final backend = _errorMessageFromBody(res.body);
      throw ApiException(
        _mintUserMessage(res.statusCode, backend),
        statusCode: res.statusCode,
        body: res.body,
      );
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) throw ApiException('Unexpected server response. Please try again.');
    return Map<String, dynamic>.from(decoded);
  }

  Future<Map<String, dynamic>> create({
    required String serialNo,
    required String model,
    required String nfcHash,
    String? nfcTagRef,
    String? qrRef,
    String? manufacturerId,
    String? initialStatus,
    String? packagingBatchId,
  }) async {
    http.Response res;
    try {
      res = await _client.post('/api/watches/create', body: {
        'serialNo': serialNo,
        'model': model,
        'nfcHash': nfcHash,
        'nfcTagRef': nfcTagRef ?? '',
        'qrRef': qrRef ?? '',
        'manufacturerId': manufacturerId ?? '',
        'initialStatus': initialStatus ?? '',
        'packagingBatchId': packagingBatchId ?? '',
      });
    } catch (e) {
      throw ApiException(UserFriendlyError.from(operation: 'create a watch', exception: e));
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        UserFriendlyError.from(operation: 'create a watch', statusCode: res.statusCode),
        statusCode: res.statusCode,
        body: res.body,
      );
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) throw ApiException('Unexpected server response. Please try again.');
    return Map<String, dynamic>.from(decoded);
  }

  Future<Map<String, dynamic>> transfer({
    required String watchId,
    required String newOwner,
    required String actingAs,
  }) async {
    http.Response res;
    try {
      res = await _client.post('/api/watches/$watchId/transfer', body: {
        'newOwner': newOwner,
        'actingAs': actingAs,
      });
    } catch (e) {
      throw ApiException(UserFriendlyError.from(operation: 'transfer ownership', exception: e));
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        UserFriendlyError.from(operation: 'transfer ownership', statusCode: res.statusCode),
        statusCode: res.statusCode,
        body: res.body,
      );
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) throw ApiException('Unexpected server response. Please try again.');
    return Map<String, dynamic>.from(decoded);
  }

  Future<Map<String, dynamic>> proposeDualOrgTransfer({
    required String watchId,
    required String newOwner,
    required String actingAs,
  }) async {
    http.Response res;
    try {
      res = await _client.post('/api/watches/$watchId/ownership/dual-org/propose', body: {
        'newOwner': newOwner,
        'actingAs': actingAs,
      });
    } catch (e) {
      throw ApiException(UserFriendlyError.from(operation: 'start the transfer', exception: e));
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        UserFriendlyError.from(operation: 'start the transfer', statusCode: res.statusCode),
        statusCode: res.statusCode,
        body: res.body,
      );
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) throw ApiException('Unexpected server response. Please try again.');
    return Map<String, dynamic>.from(decoded);
  }

  Future<Map<String, dynamic>> confirmSeller({
    required String watchId,
    required String actingAs,
  }) async {
    http.Response res;
    try {
      res = await _client.post('/api/watches/$watchId/ownership/dual-org/confirm-seller', body: {
        'actingAs': actingAs,
      });
    } catch (e) {
      throw ApiException(UserFriendlyError.from(operation: 'confirm transfer (seller)', exception: e));
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        UserFriendlyError.from(operation: 'confirm transfer (seller)', statusCode: res.statusCode),
        statusCode: res.statusCode,
        body: res.body,
      );
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) throw ApiException('Unexpected server response. Please try again.');
    return Map<String, dynamic>.from(decoded);
  }

  Future<Map<String, dynamic>> confirmReceiver({
    required String watchId,
    required String actingAs,
  }) async {
    http.Response res;
    try {
      res = await _client.post('/api/watches/$watchId/ownership/dual-org/confirm-receiver', body: {
        'actingAs': actingAs,
      });
    } catch (e) {
      throw ApiException(UserFriendlyError.from(operation: 'confirm transfer (receiver)', exception: e));
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        UserFriendlyError.from(operation: 'confirm transfer (receiver)', statusCode: res.statusCode),
        statusCode: res.statusCode,
        body: res.body,
      );
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) throw ApiException('Unexpected server response. Please try again.');
    return Map<String, dynamic>.from(decoded);
  }

  Future<Map<String, dynamic>> dualOrgStatus({required String watchId}) async {
    http.Response res;
    try {
      res = await _client.get('/api/watches/$watchId/ownership/dual-org/status');
    } catch (e) {
      throw ApiException(UserFriendlyError.from(operation: 'check transfer status', exception: e));
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        UserFriendlyError.from(operation: 'check transfer status', statusCode: res.statusCode),
        statusCode: res.statusCode,
        body: res.body,
      );
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) throw ApiException('Unexpected server response. Please try again.');
    return Map<String, dynamic>.from(decoded);
  }

  Future<Map<String, dynamic>> soldToCustomer({
    required String watchId,
    required String customerIdHash,
    required String actingAs,
    String? saleTimestampIso,
  }) async {
    http.Response res;
    try {
      res = await _client.post('/api/watches/$watchId/sold', body: {
        'customerIdHash': customerIdHash,
        'saleTimestampIso': saleTimestampIso ?? '',
        'actingAs': actingAs,
      });
    } catch (e) {
      throw ApiException(UserFriendlyError.from(operation: 'sell the watch', exception: e));
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final backend = _errorMessageFromBody(res.body);
      throw ApiException(
        _sellUserMessage(res.statusCode, backend),
        statusCode: res.statusCode,
        body: res.body,
      );
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) throw ApiException('Unexpected server response. Please try again.');
    return Map<String, dynamic>.from(decoded);
  }
}


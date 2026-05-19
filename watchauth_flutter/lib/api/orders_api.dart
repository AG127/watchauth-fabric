import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/user_friendly_error.dart';
import '../services/api_client.dart';
import 'api_exception.dart';

class OrdersApi {
  OrdersApi({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<Map<String, dynamic>> placeOrder({
    required String model,
    required int quantity,
    String? notes,
  }) async {
    http.Response res;
    try {
      res = await _client.post('/api/orders', body: {
        'model': model,
        'quantity': quantity,
        'notes': notes ?? '',
      });
    } catch (e) {
      throw ApiException(UserFriendlyError.from(operation: 'place an order', exception: e));
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        UserFriendlyError.from(operation: 'place an order', statusCode: res.statusCode),
        statusCode: res.statusCode,
        body: res.body,
      );
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) throw ApiException('Unexpected server response. Please try again.');
    return Map<String, dynamic>.from(decoded);
  }
}


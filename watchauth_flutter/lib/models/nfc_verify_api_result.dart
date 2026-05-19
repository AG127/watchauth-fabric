/// Response from {@code POST /api/nfc/verify}.
class NfcVerifyApiResult {
  const NfcVerifyApiResult({
    required this.status,
    this.watchId,
    this.brand,
    this.model,
    this.owner,
    this.timestamp,
  });

  final String status;
  final String? watchId;
  final String? brand;
  final String? model;
  final String? owner;
  final String? timestamp;

  bool get isAuthentic => status.toUpperCase() == 'AUTHENTIC';

  factory NfcVerifyApiResult.fromJson(Map<String, dynamic> json) {
    return NfcVerifyApiResult(
      status: (json['status'] as String? ?? '').trim(),
      watchId: json['watchId'] as String?,
      brand: json['brand'] as String?,
      model: json['model'] as String?,
      owner: json['owner'] as String?,
      timestamp: json['timestamp'] as String?,
    );
  }
}

class NfcWriteApiResult {
  const NfcWriteApiResult({
    required this.status,
    required this.watchId,
    required this.payload,
    this.tagId,
    this.message,
  });

  final String status;
  final String watchId;
  final String payload;
  final String? tagId;
  final String? message;

  factory NfcWriteApiResult.fromJson(Map<String, dynamic> json) {
    return NfcWriteApiResult(
      status: (json['status'] as String? ?? '').trim(),
      watchId: (json['watchId'] as String? ?? '').trim(),
      payload: (json['payload'] as String? ?? '').trim(),
      tagId: json['tagId'] as String?,
      message: json['message'] as String?,
    );
  }
}

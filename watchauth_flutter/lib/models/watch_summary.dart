class WatchSummary {
  WatchSummary({
    required this.watchId,
    required this.serialNo,
    required this.model,
    required this.currentOwner,
    required this.supplyChainStatus,
    this.pendingTransferTo,
  });

  final String watchId;
  final String serialNo;
  final String model;
  final String currentOwner;
  final String supplyChainStatus;
  final String? pendingTransferTo;

  static WatchSummary fromJson(Map<String, dynamic> json) {
    final pending = (json['pendingTransferTo'] ?? '').toString();
    return WatchSummary(
      watchId: (json['watchId'] ?? '').toString(),
      serialNo: (json['serialNo'] ?? '').toString(),
      model: (json['model'] ?? '').toString(),
      currentOwner: (json['currentOwner'] ?? '').toString(),
      supplyChainStatus: (json['supplyChainStatus'] ?? '').toString(),
      pendingTransferTo: pending.isEmpty ? null : pending,
    );
  }
}


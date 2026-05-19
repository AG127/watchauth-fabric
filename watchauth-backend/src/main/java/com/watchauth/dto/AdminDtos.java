package com.watchauth.dto;

public final class AdminDtos {

    public record TransferAuditRow(
            String watchId,
            String serialNo,
            String timestamp,
            String from,
            String to,
            String txId
    ) {}

    public record DashboardMetrics(
            long totalRegistered,
            long sold,
            long pendingDeliveries,
            long suspiciousAssets,
            long failedVerificationEvents
    ) {}

    private AdminDtos() {}
}


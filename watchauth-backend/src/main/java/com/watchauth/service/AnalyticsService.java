package com.watchauth.service;

import com.watchauth.dto.AdminDtos;
import com.watchauth.model.Watch;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.stream.Collectors;

/**
 * Admin views built from chaincode reads (suitable for demo scale).
 */
@Service
public class AnalyticsService {

    private final WatchService watchService;

    public AnalyticsService(WatchService watchService) {
        this.watchService = watchService;
    }

    public List<Watch> getAssetsByStatus(Watch.SupplyChainStatus status) throws Exception {
        return watchService.getAllWatches().stream()
                .filter(w -> status == null || (w.getSupplyChainStatus() != null && status.equals(w.getSupplyChainStatus())))
                .collect(Collectors.toList());
    }

    public List<Watch> getVerificationAnomalies() throws Exception {
        List<Watch> all = watchService.getAllWatches();
        List<Watch> out = new ArrayList<>();
        for (Watch w : all) {
            if (w.getStatus() == Watch.Status.SUSPICIOUS || w.getStatus() == Watch.Status.FAKE) {
                out.add(w);
                continue;
            }
            if (w.getVerificationEvents() != null) {
                boolean bad = w.getVerificationEvents().stream()
                        .anyMatch(v -> "FAIL".equalsIgnoreCase(v.getResult()));
                if (bad) {
                    out.add(w);
                }
            }
        }
        return out;
    }

    public List<AdminDtos.TransferAuditRow> getTransferAuditLog() throws Exception {
        List<AdminDtos.TransferAuditRow> rows = new ArrayList<>();
        for (Watch w : watchService.getAllWatches()) {
            if (w.getHistory() == null) {
                continue;
            }
            w.getHistory().forEach(h -> {
                rows.add(new AdminDtos.TransferAuditRow(
                        w.getWatchId(),
                        w.getSerialNo(),
                        h.getTimestamp(),
                        h.getFrom(),
                        h.getTo(),
                        h.getTxId()
                ));
            });
        }
        return rows;
    }

    public List<Watch> searchAssets(String query, String serial, String model, String batch, String ownerHash)
            throws Exception {
        String q = query == null ? "" : query.toLowerCase(Locale.ROOT);
        String s = serial == null ? "" : serial.toLowerCase(Locale.ROOT);
        String m = model == null ? "" : model.toLowerCase(Locale.ROOT);
        String b = batch == null ? "" : batch.toLowerCase(Locale.ROOT);
        String o = ownerHash == null ? "" : ownerHash.toLowerCase(Locale.ROOT);

        List<Watch> all = watchService.getAllWatches();
        List<Watch> out = new ArrayList<>();
        for (Watch w : all) {
            if (!s.isEmpty() && (w.getSerialNo() == null || !w.getSerialNo().toLowerCase(Locale.ROOT).contains(s))) {
                continue;
            }
            if (!m.isEmpty() && (w.getModel() == null || !w.getModel().toLowerCase(Locale.ROOT).contains(m))) {
                continue;
            }
            if (!b.isEmpty() && (w.getPackagingBatchId() == null
                    || !w.getPackagingBatchId().toLowerCase(Locale.ROOT).contains(b))) {
                continue;
            }
            if (!o.isEmpty() && (w.getCurrentOwner() == null
                    || !w.getCurrentOwner().toLowerCase(Locale.ROOT).contains(o))
                    && (w.getCustomerIdHash() == null || !w.getCustomerIdHash().toLowerCase(Locale.ROOT).contains(o))) {
                continue;
            }
            if (!q.isEmpty()) {
                String blob = (w.getWatchId() + " " + w.getSerialNo() + " " + w.getModel() + " "
                        + w.getManufacturerId() + " " + w.getQrRef()).toLowerCase(Locale.ROOT);
                if (!blob.contains(q)) {
                    continue;
                }
            }
            out.add(w);
        }
        return out;
    }

    public AdminDtos.DashboardMetrics generateDashboardMetrics() throws Exception {
        List<Watch> all = watchService.getAllWatches();
        long total = all.size();
        long sold = all.stream().filter(w -> w.getSupplyChainStatus() == Watch.SupplyChainStatus.SOLD).count();
        long pendingDelivery = all.stream()
                .filter(w -> w.getSupplyChainStatus() == Watch.SupplyChainStatus.DELIVERY_PENDING).count();
        long suspicious = all.stream().filter(w -> w.getStatus() == Watch.Status.SUSPICIOUS).count();
        long failedVerifications = all.stream()
                .mapToLong(w -> w.getVerificationEvents() == null ? 0
                        : w.getVerificationEvents().stream().filter(v -> "FAIL".equalsIgnoreCase(v.getResult())).count())
                .sum();
        return new AdminDtos.DashboardMetrics(total, sold, pendingDelivery, suspicious, failedVerifications);
    }
}

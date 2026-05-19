package com.watchauth.controller;

import com.watchauth.dto.AdminDtos;
import com.watchauth.model.Watch;
import com.watchauth.service.AnalyticsService;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/admin")
@Tag(name = "Admin")
public class AdminController {

    private final AnalyticsService analyticsService;

    public AdminController(AnalyticsService analyticsService) {
        this.analyticsService = analyticsService;
    }

    @GetMapping("/assets/by-status")
    public ResponseEntity<List<Watch>> byStatus(@RequestParam(required = false) String status) throws Exception {
        Watch.SupplyChainStatus st = null;
        if (status != null && !status.isBlank()) {
            st = Watch.SupplyChainStatus.valueOf(status.trim().toUpperCase());
        }
        return ResponseEntity.ok(analyticsService.getAssetsByStatus(st));
    }

    @GetMapping("/verification/anomalies")
    public ResponseEntity<List<Watch>> anomalies() throws Exception {
        return ResponseEntity.ok(analyticsService.getVerificationAnomalies());
    }

    @GetMapping("/transfers/audit")
    public ResponseEntity<List<AdminDtos.TransferAuditRow>> audit() throws Exception {
        return ResponseEntity.ok(analyticsService.getTransferAuditLog());
    }

    @GetMapping("/search")
    public ResponseEntity<List<Watch>> search(
            @RequestParam(required = false) String q,
            @RequestParam(required = false) String serial,
            @RequestParam(required = false) String model,
            @RequestParam(required = false) String batch,
            @RequestParam(required = false) String ownerHash) throws Exception {
        return ResponseEntity.ok(analyticsService.searchAssets(q, serial, model, batch, ownerHash));
    }

    @GetMapping("/metrics/dashboard")
    public ResponseEntity<AdminDtos.DashboardMetrics> dashboard() throws Exception {
        return ResponseEntity.ok(analyticsService.generateDashboardMetrics());
    }
}

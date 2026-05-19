package com.watchauth.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import com.watchauth.model.Watch;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;

/**
 * Request/response for {@code POST /api/nfc/verify} (tag-based lookup on ledger).
 */
public final class NfcVerifyApiDtos {

    public record NfcVerifyRequest(
            @NotBlank @Schema(description = "Raw tag id, UID hex, or payload string from the NFC read") String tagId,
            @NotBlank @Schema(description = "Caller role; must match JWT role", example = "CUSTOMER") String userRole
    ) {}

    public record NfcWriteRequest(
            @NotBlank @Schema(description = "Watch id to be written to the NFC tag") String watchId,
            @NotBlank @Schema(description = "Caller role; must match JWT role", example = "MANUFACTURER") String userRole,
            @Schema(description = "Optional physical tag id / UID captured after writing") String tagId,
            @Schema(description = "Optional payload actually written to the tag; defaults to watchId") String payload
    ) {}

    @JsonInclude(JsonInclude.Include.NON_NULL)
    public record NfcWriteResponse(
            @Schema(example = "READY") String status,
            String watchId,
            String payload,
            String tagId,
            String message
    ) {}

    @JsonInclude(JsonInclude.Include.NON_NULL)
    public record NfcVerifyResponse(
            @Schema(example = "AUTHENTIC") String status,
            String watchId,
            String brand,
            String model,
            String owner,
            @Schema(description = "ISO-8601 date (UTC)", example = "2026-01-01") String timestamp
    ) {
        public static NfcVerifyResponse fake() {
            return new NfcVerifyResponse("FAKE", null, null, null, null, null);
        }

        public static NfcVerifyResponse authentic(Watch w) {
            String brand = w.getManufacturerId() == null || w.getManufacturerId().isBlank()
                    ? "—"
                    : w.getManufacturerId();
            String owner;
            // After a retail sale we track customer ownership via customerIdHash (privacy-preserving).
            // Treat that as the real-time "owner" in NFC verification views.
            if (w.getCustomerIdHash() != null && !w.getCustomerIdHash().isBlank()) {
                owner = "CUSTOMER";
            } else {
                owner = w.getCurrentOwner() == null || w.getCurrentOwner().isBlank()
                        ? "—"
                        : w.getCurrentOwner();
            }
            String ts;
            if (w.getSaleTimestamp() > 0L) {
                ts = LocalDate.ofInstant(Instant.ofEpochMilli(w.getSaleTimestamp()), ZoneOffset.UTC).toString();
            } else {
                ts = LocalDate.now(ZoneOffset.UTC).toString();
            }
            return new NfcVerifyResponse(
                    "AUTHENTIC",
                    w.getWatchId(),
                    brand,
                    w.getModel(),
                    owner,
                    ts
            );
        }
    }

    private NfcVerifyApiDtos() {}
}

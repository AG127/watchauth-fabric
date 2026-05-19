package com.watchauth.dto;

import com.fasterxml.jackson.databind.JsonNode;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;

import java.util.List;

public final class WatchApiDtos {

    public record SupplyChainStatusRequest(@NotBlank @Schema(example = "SHIPPED") String status) {}

    public record NoteRequest(@Schema(example = "duplicate scan detected") String note) {}

    public record DeactivateRequest(@Schema(example = "replaced under warranty") String reason) {}

    public record VerificationEventRequest(
            @Schema(example = "PASS") String result,
            String deviceContext,
            String approxLocation
    ) {}

    public record DualOrgTransferStatusResponse(
            String pendingTransferTo,
            boolean sellerConfirmed,
            boolean receiverConfirmed,
            String currentOwner,
            String supplyChainStatus
    ) {}

    public record ValidateTransferResponse(
            boolean ok,
            boolean authorized,
            boolean currentOwnerMatches,
            boolean pendingRecipientMatches,
            boolean transferableState,
            String pendingTransferTo,
            boolean sellerConfirmed,
            boolean receiverConfirmed,
            boolean dualOrgPending,
            boolean needsSellerConfirm,
            boolean needsReceiverConfirm,
            String error
    ) {}

    public record LedgerHistoryEntry(
            String txId,
            String timestamp,
            boolean isDelete,
            JsonNode value
    ) {}

    public record QrVerifyResponse(
            boolean valid,
            String reason,
            String watchId,
            String supplyChainStatus
    ) {}

    public record ReplayCounterResponse(
            boolean ok,
            long lastAccepted,
            long proposed
    ) {}

    public record CanTransferResponse(
            Boolean canProposeDualOrgTransfer,
            Boolean canConfirmSeller,
            Boolean canConfirmReceiver,
            Boolean canInitiate,
            Boolean canAcceptDelivery
    ) {}

    private WatchApiDtos() {}
}


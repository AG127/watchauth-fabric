package com.watchauth.controller;

import com.watchauth.dto.ErrorResponse;
import com.watchauth.dto.MiscDtos;
import com.watchauth.dto.WatchApiDtos;
import com.watchauth.model.Watch;
import com.watchauth.service.WatchService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import jakarta.servlet.http.HttpServletRequest;
import java.util.Map;
import com.watchauth.util.HashUtils;

@RestController
@RequestMapping("/api/watches")
@Validated
@Tag(name = "Watches")
public class WatchController {

    private final WatchService watchService;

    public WatchController(WatchService watchService) {
        this.watchService = watchService;
    }

    public record MintWatchRequest(
            @NotBlank String serialNo,
            @NotBlank String model,
            @NotBlank String nfcHash
    ) {}

    public record CreateWatchRequest(
            @NotBlank String serialNo,
            @NotBlank String model,
            @NotBlank String nfcHash,
            String nfcTagRef,
            String qrRef,
            String manufacturerId,
            String initialStatus,
            String packagingBatchId
    ) {}

    /** newOwner = next party id; actingAs must equal watch.currentOwner (from GET) before this call. */
    public record TransferWatchRequest(@NotBlank String newOwner, @NotBlank String actingAs) {}

    public record MetadataRequest(
            String packagingState,
            String storeDisplayState,
            String warrantyActivated,
            String description
    ) {}

    public record SoldRequest(@NotBlank String customerIdHash, String saleTimestampIso, @NotBlank String actingAs) {}

    public record ActingAsRequest(@NotBlank String actingAs) {}

    public record RejectDeliveryRequest(String reason, @NotBlank String actingAs) {}

    public record NfcBindingRequest(@NotBlank String nfcTagRef, @NotBlank String nfcHash) {}

    public record QrBindRequest(@NotBlank String qrCode, String packagingBatchId) {}

    public record ReissueRequest(String oldQrCode, String newPackagingBatchId) {}

    @PostMapping("/mint")
    @Operation(summary = "Mint a watch (manufacturer only)")
    @ApiResponses({
            @ApiResponse(responseCode = "201", description = "Created"),
            @ApiResponse(responseCode = "400", description = "Bad Request",
                    content = @Content(schema = @Schema(implementation = ErrorResponse.class))),
            @ApiResponse(responseCode = "502", description = "Fabric gateway error",
                    content = @Content(schema = @Schema(implementation = ErrorResponse.class)))
    })
    public ResponseEntity<Watch> mintWatch(@Valid @RequestBody MintWatchRequest request) throws Exception {
        Watch watch = watchService.mintWatch(request.serialNo(), request.model(), request.nfcHash());
        return ResponseEntity.status(HttpStatus.CREATED).body(watch);
    }

    @PostMapping("/create")
    public ResponseEntity<Watch> createWatch(@Valid @RequestBody CreateWatchRequest request) throws Exception {
        Watch watch = watchService.createWatchAsset(
                request.serialNo(), request.model(), request.nfcHash(),
                request.nfcTagRef(), request.qrRef(), request.manufacturerId(),
                request.initialStatus(), request.packagingBatchId());
        return ResponseEntity.status(HttpStatus.CREATED).body(watch);
    }

    @GetMapping("/{watchId}/exists")
    public ResponseEntity<MiscDtos.ExistsResponse> exists(@PathVariable String watchId) throws Exception {
        return ResponseEntity.ok(new MiscDtos.ExistsResponse(watchService.assetExists(watchId)));
    }

    @GetMapping("/{watchId}")
    public ResponseEntity<Watch> getWatch(@PathVariable String watchId) throws Exception {
        return ResponseEntity.ok(watchService.getWatch(watchId));
    }

    @GetMapping
    public ResponseEntity<java.util.List<Watch>> getAllWatches() throws Exception {
        return ResponseEntity.ok(watchService.getAllWatches());
    }

    /**
     * Returns only watches relevant to the current user:
     * - owned by me (currentOwner)
     * - or pending transfer to me (pendingTransferTo)
     *
     * Manufacturer ownership is tracked by org (jwtOrg); distributor/retailer by username (jwtSubject).
     */
    @GetMapping("/mine")
    public ResponseEntity<java.util.List<Watch>> mine(HttpServletRequest request) throws Exception {
        String role = (String) request.getAttribute("jwtRole");
        String subject = (String) request.getAttribute("jwtSubject");
        String org = (String) request.getAttribute("jwtOrg");
        if (role == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED).build();
        }
        final String upperRole = role.trim().toUpperCase();
        final String me = "MANUFACTURER".equalsIgnoreCase(upperRole)
                ? (org == null ? "" : org)
                : (subject == null ? "" : subject);
        final String customerIdHash = "CUSTOMER".equalsIgnoreCase(upperRole)
                ? HashUtils.sha256Hex(me)
                : "";
        java.util.List<Watch> all = watchService.getAllWatches();
        java.util.List<Watch> out = new java.util.ArrayList<>();
        for (Watch w : all) {
            boolean mineByOwner = me.equalsIgnoreCase(w.getCurrentOwner()) || me.equalsIgnoreCase(w.getPendingTransferTo());
            boolean mineBySale = "CUSTOMER".equalsIgnoreCase(upperRole)
                    && customerIdHash.equalsIgnoreCase(w.getCustomerIdHash());
            if (mineByOwner || mineBySale) {
                out.add(w);
            }
        }
        return ResponseEntity.ok(out);
    }

    @GetMapping("/{watchId}/ledger-history")
    @Operation(summary = "Fabric key history for a watchId")
    public ResponseEntity<java.util.List<WatchApiDtos.LedgerHistoryEntry>> ledgerHistory(@PathVariable String watchId)
            throws Exception {
        return ResponseEntity.ok(watchService.getWatchHistory(watchId));
    }

    @PatchMapping("/{watchId}/metadata")
    public ResponseEntity<Watch> metadata(@PathVariable String watchId, @RequestBody MetadataRequest request)
            throws Exception {
        return ResponseEntity.ok(watchService.updateWatchMetadata(watchId,
                request.packagingState(), request.storeDisplayState(),
                request.warrantyActivated(), request.description()));
    }

    /**
     * Dual-org transfer: seller proposes {@code newOwner}. Ownership updates only after both
     * confirm-seller and confirm-receiver (order independent).
     */
    @PostMapping("/{watchId}/ownership/dual-org/propose")
    public ResponseEntity<Watch> proposeDualOrg(@PathVariable String watchId,
                                                @Valid @RequestBody TransferWatchRequest request) throws Exception {
        return ResponseEntity.ok(watchService.proposeDualOrgTransfer(watchId, request.newOwner(), request.actingAs()));
    }

    /** Previous org (seller) approves the handoff. */
    @PostMapping("/{watchId}/ownership/dual-org/confirm-seller")
    public ResponseEntity<Watch> confirmSeller(@PathVariable String watchId,
                                               @Valid @RequestBody ActingAsRequest request) throws Exception {
        return ResponseEntity.ok(watchService.confirmTransferSeller(watchId, request.actingAs()));
    }

    /** New org (receiver) approves; when both confirmations are true, ownership moves to {@code pendingTransferTo}. */
    @PostMapping("/{watchId}/ownership/dual-org/confirm-receiver")
    public ResponseEntity<Watch> confirmReceiver(@PathVariable String watchId,
                                                 @Valid @RequestBody ActingAsRequest request) throws Exception {
        return ResponseEntity.ok(watchService.confirmTransferReceiver(watchId, request.actingAs()));
    }

    @GetMapping("/{watchId}/ownership/dual-org/status")
    public ResponseEntity<WatchApiDtos.DualOrgTransferStatusResponse> dualOrgStatus(@PathVariable String watchId)
            throws Exception {
        return ResponseEntity.ok(watchService.getDualOrgTransferStatus(watchId));
    }

    /** Alias for dual-org propose (same body as {@code /ownership/dual-org/propose}). */
    @PostMapping("/{watchId}/ownership/initiate")
    public ResponseEntity<Watch> initiateOwnershipLegacy(@PathVariable String watchId,
                                                         @Valid @RequestBody TransferWatchRequest request)
            throws Exception {
        return ResponseEntity.ok(watchService.proposeDualOrgTransfer(watchId, request.newOwner(), request.actingAs()));
    }

    @PostMapping("/{watchId}/ownership/reject")
    public ResponseEntity<Watch> rejectDelivery(@PathVariable String watchId,
                                                @Valid @RequestBody RejectDeliveryRequest body) throws Exception {
        return ResponseEntity.ok(watchService.rejectDelivery(watchId, body.reason(), body.actingAs()));
    }

    @PostMapping("/{watchId}/transfer")
    public ResponseEntity<Watch> transferWatch(@PathVariable String watchId,
                                                @Valid @RequestBody TransferWatchRequest request) throws Exception {
        return ResponseEntity.ok(watchService.transferWatch(watchId, request.newOwner(), request.actingAs()));
    }

    @GetMapping("/{watchId}/validate-transfer")
    public ResponseEntity<WatchApiDtos.ValidateTransferResponse> validateTransfer(@PathVariable String watchId,
                                                   @RequestParam(required = false) String actingAs) throws Exception {
        return ResponseEntity.ok(watchService.validateTransferRequest(watchId, actingAs == null ? "" : actingAs));
    }

    @PostMapping("/{watchId}/sold")
    public ResponseEntity<Watch> sold(@PathVariable String watchId, @Valid @RequestBody SoldRequest request)
            throws Exception {
        return ResponseEntity.ok(watchService.markSoldToCustomer(watchId,
                request.customerIdHash(), request.saleTimestampIso(), request.actingAs()));
    }

    @PatchMapping("/{watchId}/supply-chain-status")
    public ResponseEntity<Watch> supplyStatus(@PathVariable String watchId,
                                              @Valid @RequestBody WatchApiDtos.SupplyChainStatusRequest body)
            throws Exception {
        return ResponseEntity.ok(watchService.updateSupplyChainStatus(watchId, body.status()));
    }

    @PostMapping("/{watchId}/package/sealed")
    public ResponseEntity<Watch> sealed(@PathVariable String watchId) throws Exception {
        return ResponseEntity.ok(watchService.markPackageSealed(watchId));
    }

    @PostMapping("/{watchId}/package/opened")
    public ResponseEntity<Watch> opened(@PathVariable String watchId) throws Exception {
        return ResponseEntity.ok(watchService.markPackageOpened(watchId));
    }

    @PostMapping("/{watchId}/flag-suspicious")
    public ResponseEntity<Watch> flag(@PathVariable String watchId,
                                      @RequestBody(required = false) WatchApiDtos.NoteRequest body) throws Exception {
        return ResponseEntity.ok(watchService.flagAssetAsSuspicious(watchId, body == null ? null : body.note()));
    }

    @PostMapping("/{watchId}/deactivate")
    public ResponseEntity<Watch> deactivate(@PathVariable String watchId,
                                            @RequestBody(required = false) WatchApiDtos.DeactivateRequest body)
            throws Exception {
        return ResponseEntity.ok(watchService.deactivateAsset(watchId, body == null ? null : body.reason()));
    }

    @PostMapping("/{watchId}/nfc/binding")
    public ResponseEntity<Watch> nfcBinding(@PathVariable String watchId, @Valid @RequestBody NfcBindingRequest req)
            throws Exception {
        return ResponseEntity.ok(watchService.registerNfcBinding(watchId, req.nfcTagRef(), req.nfcHash()));
    }

    @PostMapping("/{watchId}/verification-event")
    public ResponseEntity<Watch> verificationEvent(@PathVariable String watchId,
                                                   @RequestBody WatchApiDtos.VerificationEventRequest body) throws Exception {
        return ResponseEntity.ok(watchService.recordVerificationEvent(watchId,
                body.result(), body.deviceContext(), body.approxLocation()));
    }

    @PostMapping("/{watchId}/qr/generate")
    public ResponseEntity<MiscDtos.QrCodeResponse> generateQr(@PathVariable String watchId) throws Exception {
        String code = watchService.generateBoxQr(watchId);
        return ResponseEntity.ok(new MiscDtos.QrCodeResponse(code));
    }

    @PostMapping("/{watchId}/qr/bind")
    public ResponseEntity<Watch> bindQr(@PathVariable String watchId, @Valid @RequestBody QrBindRequest req)
            throws Exception {
        return ResponseEntity.ok(watchService.bindQrToAsset(watchId, req.qrCode(), req.packagingBatchId()));
    }

    @PostMapping("/{watchId}/qr/reissue")
    public ResponseEntity<Watch> reissue(@PathVariable String watchId, @RequestBody ReissueRequest req) throws Exception {
        return ResponseEntity.ok(watchService.reissuePackagingCode(watchId, req.oldQrCode(), req.newPackagingBatchId()));
    }
}

package com.watchauth.controller;

import com.watchauth.dto.NfcVerifyApiDtos;
import com.watchauth.dto.VerifyApiDtos;
import com.watchauth.dto.VerifyDtos;
import com.watchauth.dto.WatchApiDtos;
import com.watchauth.dto.ErrorResponse;
import com.watchauth.service.WatchService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.util.Map;

@RestController
@RequestMapping("/api")
@Tag(name = "Verify")
public class NfcQrController {

    private final WatchService watchService;

    public NfcQrController(WatchService watchService) {
        this.watchService = watchService;
    }

    /** Backward-compatible path used by scripts and mobile clients. */
    @PostMapping("/verify")
    @Operation(summary = "Verify NFC (simple hash match)")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "OK"),
            @ApiResponse(responseCode = "400", description = "Bad Request",
                    content = @Content(schema = @Schema(implementation = ErrorResponse.class))),
            @ApiResponse(responseCode = "502", description = "Fabric gateway error",
                    content = @Content(schema = @Schema(implementation = ErrorResponse.class)))
    })
    public ResponseEntity<VerifyApiDtos.VerifyResponse> verify(@Valid @RequestBody VerifyDtos.VerifyRequest request)
            throws Exception {
        String nfcResponseHash = request.nfcResponse();
        boolean authentic = watchService.verifyNfcScan(request.watchId(), nfcResponseHash);
        return ResponseEntity.ok(new VerifyApiDtos.VerifyResponse(
                request.watchId(),
                authentic,
                authentic ? "AUTHENTIC" : "FAKE_OR_SUSPICIOUS",
                request.phoneId()
        ));
    }

    @PostMapping("/verify-tap")
    public ResponseEntity<VerifyApiDtos.VerifyTapResponse> verifyTap(@Valid @RequestBody VerifyDtos.VerifyTapRequest request)
            throws Exception {
        boolean authentic = watchService.verifyNfcTap(request.watchId(), request.nfcResponse(),
                request.readCounter(), request.deviceContext(), request.approxLocation());
        return ResponseEntity.ok(new VerifyApiDtos.VerifyTapResponse(request.watchId(), authentic));
    }

    /**
     * Tag-centric NFC verification: looks up a registered watch by tag id / UID / hash (read-only evaluate).
     * Allowed JWT roles: MANUFACTURER, CUSTOMER, RETAILER, DISTRIBUTOR. {@code userRole} must match the JWT role.
     */
    @PostMapping("/nfc/verify")
    @Operation(summary = "Verify NFC tag against registered ledger asset")
    public ResponseEntity<NfcVerifyApiDtos.NfcVerifyResponse> verifyNfcTag(
            HttpServletRequest httpRequest,
            @Valid @RequestBody NfcVerifyApiDtos.NfcVerifyRequest body) throws Exception {
        requireRole(httpRequest, body.userRole(), "MANUFACTURER", "CUSTOMER", "RETAILER", "DISTRIBUTOR");
        return ResponseEntity.ok(watchService.verifyNfcTagRegistration(body.tagId()));
    }

    @PostMapping("/nfc/write")
    @Operation(summary = "Prepare / register NFC write (manufacturer only)")
    public ResponseEntity<NfcVerifyApiDtos.NfcWriteResponse> writeNfcTag(
            HttpServletRequest httpRequest,
            @Valid @RequestBody NfcVerifyApiDtos.NfcWriteRequest body) throws Exception {
        requireRole(httpRequest, body.userRole(), "MANUFACTURER");
        return ResponseEntity.ok(
                watchService.prepareNfcWrite(body.watchId(), body.tagId(), body.payload())
        );
    }

    @PostMapping("/nfc/validate-sun")
    public ResponseEntity<Map<String, Boolean>> validateSun(@Valid @RequestBody VerifyApiDtos.SunValidateRequest body)
            throws Exception {
        boolean ok = watchService.validateSunMessage(body.watchId(), body.sunMessageHex());
        return ResponseEntity.ok(Map.of("valid", ok));
    }

    @GetMapping("/nfc/replay-check/{watchId}")
    public ResponseEntity<WatchApiDtos.ReplayCounterResponse> replayCheck(@PathVariable String watchId,
                                                                          @RequestParam long proposedCounter)
            throws Exception {
        return ResponseEntity.ok(watchService.checkReplayCounter(watchId, proposedCounter));
    }

    @PostMapping("/qr/verify")
    public ResponseEntity<WatchApiDtos.QrVerifyResponse> verifyQr(@Valid @RequestBody VerifyApiDtos.QrVerifyRequest body)
            throws Exception {
        return ResponseEntity.ok(watchService.verifyBoxQr(body.qrCode(), body.expectedStage()));
    }

    private static String requireRole(HttpServletRequest httpRequest, String requestedRole, String... allowedRoles) {
        String jwtRole = (String) httpRequest.getAttribute("jwtRole");
        if (jwtRole == null || jwtRole.isBlank()) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Access Denied");
        }
        String actual = jwtRole.trim();
        boolean allowed = false;
        for (String allowedRole : allowedRoles) {
            if (allowedRole.equalsIgnoreCase(actual)) {
                allowed = true;
                break;
            }
        }
        if (!allowed) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Access Denied");
        }
        if (requestedRole == null || requestedRole.isBlank() || !actual.equalsIgnoreCase(requestedRole.trim())) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Access Denied");
        }
        return actual;
    }
}

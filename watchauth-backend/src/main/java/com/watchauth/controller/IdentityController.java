package com.watchauth.controller;

import com.watchauth.dto.MiscDtos;
import com.watchauth.dto.WatchApiDtos;
import com.watchauth.service.WatchService;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/identity")
@Tag(name = "Identity")
public class IdentityController {

    private final WatchService watchService;

    public IdentityController(WatchService watchService) {
        this.watchService = watchService;
    }

    @GetMapping("/invoker")
    public ResponseEntity<MiscDtos.InvokerResponse> invoker() throws Exception {
        return ResponseEntity.ok(new MiscDtos.InvokerResponse(watchService.getInvokerIdentity()));
    }

    @GetMapping("/msp")
    public ResponseEntity<MiscDtos.MspResponse> msp() throws Exception {
        return ResponseEntity.ok(new MiscDtos.MspResponse(watchService.getInvokerMspId()));
    }

    @GetMapping("/assert-role/{role}")
    public ResponseEntity<MiscDtos.BooleanResponse> role(@PathVariable String role) throws Exception {
        return ResponseEntity.ok(new MiscDtos.BooleanResponse(watchService.assertRole(role)));
    }

    @GetMapping("/can-create-asset")
    public ResponseEntity<MiscDtos.AllowedResponse> canCreate() throws Exception {
        return ResponseEntity.ok(new MiscDtos.AllowedResponse(watchService.canCreateAsset()));
    }

    @GetMapping("/can-transfer/{watchId}")
    public ResponseEntity<WatchApiDtos.CanTransferResponse> canTransfer(@PathVariable String watchId,
                                                                        @RequestParam(required = false) String actingAs)
            throws Exception {
        return ResponseEntity.ok(watchService.canTransferAsset(watchId, actingAs == null ? "" : actingAs));
    }
}

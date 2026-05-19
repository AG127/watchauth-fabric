package com.watchauth.dto;

import jakarta.validation.constraints.NotBlank;

public final class VerifyDtos {

    public record VerifyRequest(
            @NotBlank String watchId,
            @NotBlank String nonce,
            @NotBlank String nfcResponse,
            @NotBlank String phoneId
    ) {}

    public record VerifyTapRequest(
            @NotBlank String watchId,
            @NotBlank String nfcResponse,
            long readCounter,
            String deviceContext,
            String approxLocation
    ) {}

    private VerifyDtos() {
    }
}

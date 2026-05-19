package com.watchauth.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;

public final class VerifyApiDtos {

    public record VerifyResponse(
            String watchId,
            boolean authentic,
            @Schema(example = "AUTHENTIC") String status,
            String phoneId
    ) {}

    public record VerifyTapResponse(
            String watchId,
            boolean authentic
    ) {}

    public record SunValidateRequest(@NotBlank String watchId, @NotBlank String sunMessageHex) {}

    public record QrVerifyRequest(@NotBlank String qrCode, String expectedStage) {}

    private VerifyApiDtos() {}
}


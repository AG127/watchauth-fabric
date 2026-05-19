package com.watchauth.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;

public final class AuthDtos {

    public record RegisterRequest(
            @NotBlank @Schema(example = "mfr-user") String username,
            @NotBlank @Schema(example = "demo-pass") String password,
            @NotBlank @Schema(example = "Org1") String org,
            @NotBlank @Schema(example = "manufacturer") String role
    ) {}

    public record RegisterResponse(
            String username,
            String org,
            String role
    ) {}

    public record LoginRequest(
            @NotBlank @Schema(example = "mfr-user") String username,
            @NotBlank @Schema(example = "demo-pass") String password
    ) {}

    public record TokenResponse(
            @Schema(example = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...") String accessToken,
            @Schema(example = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...") String refreshToken,
            @Schema(example = "Bearer") String tokenType
    ) {}

    public record RefreshRequest(@NotBlank String refreshToken) {}

    private AuthDtos() {}
}


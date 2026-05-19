package com.watchauth.dto;

import io.swagger.v3.oas.annotations.media.Schema;

@Schema(name = "ErrorResponse")
public record ErrorResponse(
        @Schema(example = "bad_request") String error,
        @Schema(example = "status is required") String message
) {
}


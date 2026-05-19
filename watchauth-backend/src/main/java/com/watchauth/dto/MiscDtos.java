package com.watchauth.dto;

public final class MiscDtos {

    public record ExistsResponse(boolean exists) {}

    public record QrCodeResponse(String qrCode) {}

    public record InvokerResponse(String id) {}

    public record MspResponse(String mspId) {}

    public record BooleanResponse(boolean ok) {}

    public record AllowedResponse(boolean allowed) {}

    private MiscDtos() {}
}


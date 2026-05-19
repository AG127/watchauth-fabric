package com.watchauth.controller;

import com.watchauth.dto.AuthDtos;
import com.watchauth.dto.ErrorResponse;
import com.watchauth.model.PartnerUser;
import com.watchauth.security.JwtService;
import com.watchauth.service.PartnerUserService;
import io.jsonwebtoken.Claims;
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
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/auth")
@Validated
@Tag(name = "Auth")
public class AuthController {

    private final PartnerUserService partnerUserService;
    private final JwtService jwtService;

    public AuthController(PartnerUserService partnerUserService, JwtService jwtService) {
        this.partnerUserService = partnerUserService;
        this.jwtService = jwtService;
    }

    @PostMapping("/register")
    @Operation(summary = "Register a partner/admin user (stored in MySQL)")
    @ApiResponses({
            @ApiResponse(responseCode = "201", description = "Created"),
            @ApiResponse(responseCode = "400", description = "Bad Request",
                    content = @Content(schema = @Schema(implementation = ErrorResponse.class)))
    })
    public ResponseEntity<AuthDtos.RegisterResponse> register(@RequestBody @Validated AuthDtos.RegisterRequest req) {
        PartnerUser u = partnerUserService.register(req.username(), req.password(), req.org(), req.role());
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(new AuthDtos.RegisterResponse(u.getUsername(), u.getOrg(), u.getRole()));
    }

    @PostMapping("/login")
    @Operation(summary = "Login and obtain access/refresh JWTs")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "OK"),
            @ApiResponse(responseCode = "401", description = "Invalid credentials",
                    content = @Content(schema = @Schema(implementation = ErrorResponse.class)))
    })
    public ResponseEntity<AuthDtos.TokenResponse> login(@RequestBody @Validated AuthDtos.LoginRequest req) {
        PartnerUser u = partnerUserService.findByUsername(req.username())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Invalid credentials"));
        if (!partnerUserService.verifyPassword(u, req.password())) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Invalid credentials");
        }
        String access = jwtService.generateAccessToken(u.getUsername(), u.getOrg(), u.getRole());
        String refresh = jwtService.generateRefreshToken(u.getUsername());
        return ResponseEntity.ok(new AuthDtos.TokenResponse(access, refresh, "Bearer"));
    }

    @PostMapping("/refresh")
    @Operation(summary = "Refresh access token using refresh token")
    @ApiResponses({
            @ApiResponse(responseCode = "200", description = "OK"),
            @ApiResponse(responseCode = "401", description = "Invalid refresh token",
                    content = @Content(schema = @Schema(implementation = ErrorResponse.class)))
    })
    public ResponseEntity<AuthDtos.TokenResponse> refresh(@RequestBody @Validated AuthDtos.RefreshRequest req) {
        Claims claims = jwtService.parseAndValidate(req.refreshToken());
        if (!jwtService.isRefreshToken(claims)) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Not a refresh token");
        }
        String subject = claims.getSubject();
        PartnerUser u = partnerUserService.findByUsername(subject)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "User not found"));
        String access = jwtService.generateAccessToken(u.getUsername(), u.getOrg(), u.getRole());
        String refresh = jwtService.generateRefreshToken(u.getUsername());
        return ResponseEntity.ok(new AuthDtos.TokenResponse(access, refresh, "Bearer"));
    }
}

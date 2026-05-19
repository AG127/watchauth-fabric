package com.watchauth.controller;

import com.watchauth.dto.ErrorResponse;
import com.watchauth.model.Order;
import com.watchauth.service.OrderService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/orders")
@Validated
@Tag(name = "Orders")
public class OrderController {

    private final OrderService orderService;

    public OrderController(OrderService orderService) {
        this.orderService = orderService;
    }

    public record PlaceOrderRequest(@NotBlank String model, @Min(1) int quantity, String notes) {}

    @PostMapping
    @Operation(summary = "Place an order (retailer only)")
    @ApiResponses({
            @ApiResponse(responseCode = "201", description = "Created"),
            @ApiResponse(responseCode = "401", description = "Unauthorized",
                    content = @Content(schema = @Schema(implementation = ErrorResponse.class))),
            @ApiResponse(responseCode = "403", description = "Forbidden",
                    content = @Content(schema = @Schema(implementation = ErrorResponse.class)))
    })
    public ResponseEntity<Order> place(@Valid @RequestBody PlaceOrderRequest body, HttpServletRequest request) {
        String role = (String) request.getAttribute("jwtRole");
        if (role == null) return ResponseEntity.status(HttpStatus.UNAUTHORIZED).build();
        if (!"RETAILER".equalsIgnoreCase(role)) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).build();
        }
        String subject = (String) request.getAttribute("jwtSubject");
        Order o = orderService.placeOrder(subject, body.model(), body.quantity(), body.notes());
        return ResponseEntity.status(HttpStatus.CREATED).body(o);
    }

    @GetMapping
    @Operation(summary = "List my orders (retailer only)")
    public ResponseEntity<List<Order>> myOrders(HttpServletRequest request) {
        String role = (String) request.getAttribute("jwtRole");
        if (role == null) return ResponseEntity.status(HttpStatus.UNAUTHORIZED).build();
        if (!"RETAILER".equalsIgnoreCase(role)) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).build();
        }
        String subject = (String) request.getAttribute("jwtSubject");
        return ResponseEntity.ok(orderService.listForRetailer(subject));
    }
}


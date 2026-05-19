package com.watchauth.model;

import java.time.Instant;

public class Order {
    private final String orderId;
    private final String retailerUsername;
    private final String model;
    private final int quantity;
    private final String notes;
    private final Instant createdAt;

    public Order(String orderId, String retailerUsername, String model, int quantity, String notes, Instant createdAt) {
        this.orderId = orderId;
        this.retailerUsername = retailerUsername;
        this.model = model;
        this.quantity = quantity;
        this.notes = notes;
        this.createdAt = createdAt;
    }

    public String getOrderId() {
        return orderId;
    }

    public String getRetailerUsername() {
        return retailerUsername;
    }

    public String getModel() {
        return model;
    }

    public int getQuantity() {
        return quantity;
    }

    public String getNotes() {
        return notes;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }
}


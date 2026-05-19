package com.watchauth.service;

import com.watchauth.model.Order;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;

@Service
public class OrderService {

    private final Map<String, Order> orders = new ConcurrentHashMap<>();

    public Order placeOrder(String retailerUsername, String model, int quantity, String notes) {
        String id = UUID.randomUUID().toString();
        Order o = new Order(id, retailerUsername, model, quantity, notes == null ? "" : notes, Instant.now());
        orders.put(id, o);
        return o;
    }

    public List<Order> listForRetailer(String retailerUsername) {
        List<Order> out = new ArrayList<>();
        for (Order o : orders.values()) {
            if (o.getRetailerUsername().equalsIgnoreCase(retailerUsername)) {
                out.add(o);
            }
        }
        return out;
    }
}


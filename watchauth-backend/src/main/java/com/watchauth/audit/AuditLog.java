package com.watchauth.audit;

import jakarta.persistence.*;

import java.time.Instant;

@Entity
@Table(name = "audit_logs")
public class AuditLog {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private Instant createdAt = Instant.now();

    @Column(nullable = false)
    private String operation;

    private String actor; // jwtSubject
    private String org;   // jwtOrg
    private String role;  // jwtRole

    private String watchId;
    private String orderId;

    @Column(nullable = false)
    private boolean success;

    @Column(length = 2048)
    private String message;

    @Column(length = 4096)
    private String metaJson;

    protected AuditLog() {}

    public AuditLog(String operation, String actor, String org, String role,
                    String watchId, String orderId, boolean success, String message, String metaJson) {
        this.operation = operation;
        this.actor = actor;
        this.org = org;
        this.role = role;
        this.watchId = watchId;
        this.orderId = orderId;
        this.success = success;
        this.message = message;
        this.metaJson = metaJson;
    }

    public Long getId() { return id; }
    public Instant getCreatedAt() { return createdAt; }
    public String getOperation() { return operation; }
    public String getActor() { return actor; }
    public String getOrg() { return org; }
    public String getRole() { return role; }
    public String getWatchId() { return watchId; }
    public String getOrderId() { return orderId; }
    public boolean isSuccess() { return success; }
    public String getMessage() { return message; }
    public String getMetaJson() { return metaJson; }
}


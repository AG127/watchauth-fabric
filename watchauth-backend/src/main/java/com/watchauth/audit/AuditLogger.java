package com.watchauth.audit;

import jakarta.servlet.http.HttpServletRequest;
import org.springframework.stereotype.Service;

@Service
public class AuditLogger {
    private final AuditLogRepository repo;

    public AuditLogger(AuditLogRepository repo) {
        this.repo = repo;
    }

    public void log(HttpServletRequest request,
                    String operation,
                    String watchId,
                    String orderId,
                    boolean success,
                    String message,
                    String metaJson) {
        String actor = request == null ? null : (String) request.getAttribute("jwtSubject");
        String org = request == null ? null : (String) request.getAttribute("jwtOrg");
        String role = request == null ? null : (String) request.getAttribute("jwtRole");
        try {
            repo.save(new AuditLog(operation, actor, org, role, watchId, orderId, success, message, metaJson));
        } catch (Exception ignored) {
            // Audit logging must never break the API.
        }
    }
}


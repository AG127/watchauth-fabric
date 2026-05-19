package com.watchauth.audit;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.time.Duration;
import java.time.Instant;

@Component
@Order(Ordered.LOWEST_PRECEDENCE)
public class AuditTrailFilter extends OncePerRequestFilter {

    private final AuditLogger audit;

    public AuditTrailFilter(AuditLogger audit) {
        this.audit = audit;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain filterChain)
            throws ServletException, IOException {

        String path = request.getRequestURI();
        if (!path.startsWith("/api/")) {
            filterChain.doFilter(request, response);
            return;
        }
        if (path.startsWith("/api/auth/")) {
            // Still log auth calls, but they won't have jwtRole/jwtSubject yet.
        }

        Instant start = Instant.now();
        int status = 500;
        try {
            filterChain.doFilter(request, response);
            status = response.getStatus();
        } finally {
            long ms = Duration.between(start, Instant.now()).toMillis();
            String op = request.getMethod() + " " + path;
            boolean success = status >= 200 && status < 400;
            String msg = "status=" + status + " durationMs=" + ms;
            audit.log(request, op, extractWatchId(path), null, success, msg, null);
        }
    }

    private String extractWatchId(String path) {
        // /api/watches/{watchId}/...
        String prefix = "/api/watches/";
        if (!path.startsWith(prefix)) return null;
        String rest = path.substring(prefix.length());
        int slash = rest.indexOf('/');
        String id = (slash >= 0) ? rest.substring(0, slash) : rest;
        if (id.isBlank() || id.equalsIgnoreCase("mine")) return null;
        return id;
    }
}


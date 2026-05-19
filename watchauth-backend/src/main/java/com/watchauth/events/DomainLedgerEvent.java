package com.watchauth.events;

import java.time.Instant;

/**
 * Published after successful Fabric commits for integrations (notifications, analytics).
 */
public record DomainLedgerEvent(String operation, String watchId, Instant at) {
}

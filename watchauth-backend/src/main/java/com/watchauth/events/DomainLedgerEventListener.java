package com.watchauth.events;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

@Component
public class DomainLedgerEventListener {

    private static final Logger log = LoggerFactory.getLogger(DomainLedgerEventListener.class);

    @EventListener
    public void onCommitted(DomainLedgerEvent event) {
        log.info("Ledger commit: operation={} watchId={} at={}", event.operation(), event.watchId(), event.at());
    }
}

package com.watchauth;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class WatchAuthApplication {

    private static final Logger log = LoggerFactory.getLogger(WatchAuthApplication.class);

    public static void main(String[] args) {
        int major = Runtime.version().feature();
        log.info("Java runtime {} (feature version {})", System.getProperty("java.version"), major);
        if (major >= 24) {
            log.warn("Fabric Gateway protobufs fail on this JDK (e.g. SerializedIdentity). Stop the app and run with JAVA_HOME=.../openjdk@17 or JDK 21.");
        }
        SpringApplication.run(WatchAuthApplication.class, args);
    }
}


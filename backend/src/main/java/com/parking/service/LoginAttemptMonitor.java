package com.parking.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.slf4j.MDC;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.util.ArrayDeque;
import java.util.Deque;
import java.util.concurrent.ConcurrentHashMap;

/**
 * A7 detection: a per-IP sliding window of failed logins. When too many failures
 * land within the window, it emits a structured "credential stuffing suspected"
 * SECURITY event — the log line a SOC would alert on (pairs with centralized
 * logging in B2.9).
 */
@Component
public class LoginAttemptMonitor {

    private static final Logger log = LoggerFactory.getLogger(LoginAttemptMonitor.class);

    @Value("${security.detection.window-seconds:60}")
    private long windowSeconds;

    @Value("${security.detection.threshold:5}")
    private int threshold;

    private final ConcurrentHashMap<String, Deque<Long>> failures = new ConcurrentHashMap<>();

    public void recordFailure(String clientIp, String email) {
        long now = System.currentTimeMillis();
        long cutoff = now - windowSeconds * 1000;
        Deque<Long> hits = failures.computeIfAbsent(clientIp, k -> new ArrayDeque<>());
        int count;
        synchronized (hits) {
            hits.addLast(now);
            while (!hits.isEmpty() && hits.peekFirst() < cutoff) hits.pollFirst();
            count = hits.size();
        }
        if (count >= threshold) {
            try {
                MDC.put("event", "credential_stuffing_suspected");
                MDC.put("clientIp", clientIp);
                log.warn("SECURITY possible credential stuffing: {} failed logins in {}s from {} (last target={})",
                        count, windowSeconds, clientIp, email);
            } finally {
                MDC.clear();
            }
        }
    }

    public void reset(String clientIp) {
        failures.remove(clientIp);
    }
}

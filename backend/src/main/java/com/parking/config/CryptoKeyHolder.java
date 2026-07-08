package com.parking.config;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;
import java.util.Base64;

/**
 * Holds the AES-GCM key used to encrypt sensitive PII at rest (A4 / A04:2025).
 * The key comes from the environment (never the source). Exposed statically so
 * the JPA {@link CryptoConverter} — which Hibernate instantiates outside Spring —
 * can reach it.
 */
@Component
public class CryptoKeyHolder {

    private static final Logger log = LoggerFactory.getLogger(CryptoKeyHolder.class);

    static volatile SecretKey key;
    static volatile boolean enabled;

    public CryptoKeyHolder(@Value("${security.pii.key:}") String base64Key) {
        init(base64Key);
    }

    /** Also callable directly from unit tests (no Spring context needed). */
    public static void init(String base64Key) {
        if (base64Key == null || base64Key.isBlank()) {
            enabled = false;
            log.warn("PII field encryption DISABLED (security.pii.key not set) — sensitive fields stored in cleartext");
            return;
        }
        byte[] raw = Base64.getDecoder().decode(base64Key.trim());
        if (raw.length != 32) {
            throw new IllegalStateException("security.pii.key must be a base64-encoded 32-byte (AES-256) key");
        }
        key = new SecretKeySpec(raw, "AES");
        enabled = true;
        log.info("PII field encryption ENABLED (AES-256-GCM)");
    }
}

package com.parking.service;

import com.parking.model.RevokedToken;
import com.parking.repository.RevokedTokenRepository;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;

/**
 * Server-side JWT revocation (A2: logout that actually works). Stateless JWTs
 * cannot be un-issued, so logout records the token's id (jti) here; the auth
 * filter rejects any token whose jti is listed until it would have expired.
 */
@Service
@RequiredArgsConstructor
public class TokenDenylistService {

    private static final Logger log = LoggerFactory.getLogger(TokenDenylistService.class);
    private final RevokedTokenRepository repo;

    @Transactional
    public void revoke(String jti, Instant expiresAt) {
        if (jti == null || jti.isBlank()) return;
        if (!repo.existsByJti(jti)) {
            repo.save(RevokedToken.builder().jti(jti).expiresAt(expiresAt).build());
            log.info("SECURITY token revoked (logout): jti={}", jti);
        }
    }

    public boolean isRevoked(String jti) {
        return jti != null && repo.existsByJti(jti);
    }

    /** Housekeeping: drop entries whose token has expired anyway (hourly). */
    @Scheduled(fixedRate = 3_600_000)
    @Transactional
    public void purgeExpired() {
        int removed = repo.deleteExpired(Instant.now());
        if (removed > 0) log.debug("Purged {} expired revoked-token entries", removed);
    }
}

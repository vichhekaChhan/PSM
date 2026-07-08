package com.parking.model;

import jakarta.persistence.*;
import lombok.*;
import java.time.Instant;

/**
 * A revoked JWT id (jti). Backed by the DB so logout is honored across all
 * replicas (in-memory would only cover one pod). Purged after natural expiry.
 */
@Entity
@Table(name = "revoked_tokens")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class RevokedToken {

    @Id
    @Column(length = 64)
    private String jti;

    /** When the underlying token would expire anyway — safe to purge after this. */
    @Column(nullable = false)
    private Instant expiresAt;
}

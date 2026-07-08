package com.parking;

import com.parking.config.CryptoConverter;
import com.parking.config.CryptoKeyHolder;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * A4 / A04:2025 — sensitive PII is encrypted with a vetted algorithm (AES-256-GCM),
 * not stored in cleartext and not home-rolled/ECB. Pure unit test (no Spring context).
 */
class CryptoConverterTest {

    private final CryptoConverter converter = new CryptoConverter();

    @BeforeAll
    static void initKey() {
        // base64 of a throwaway 32-byte AES-256 key
        CryptoKeyHolder.init("MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY=");
    }

    @Test
    void encrypts_soCiphertextDiffersFromPlaintext() {
        String plain = "+1 555 010 2030";
        String stored = converter.convertToDatabaseColumn(plain);
        assertThat(stored).isNotNull().startsWith("gcm:").doesNotContain(plain);
    }

    @Test
    void roundTrips_decryptEqualsOriginal() {
        String plain = "owner@example.com";
        String stored = converter.convertToDatabaseColumn(plain);
        assertThat(converter.convertToEntityAttribute(stored)).isEqualTo(plain);
    }

    @Test
    void usesRandomIv_soRepeatedEncryptionsDiffer() {
        String plain = "same-value";
        assertThat(converter.convertToDatabaseColumn(plain))
                .isNotEqualTo(converter.convertToDatabaseColumn(plain));
    }

    @Test
    void nullPassesThrough() {
        assertThat(converter.convertToDatabaseColumn(null)).isNull();
        assertThat(converter.convertToEntityAttribute(null)).isNull();
    }
}

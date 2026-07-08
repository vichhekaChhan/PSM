package com.parking.config;

import jakarta.persistence.AttributeConverter;
import jakarta.persistence.Converter;

import javax.crypto.Cipher;
import javax.crypto.spec.GCMParameterSpec;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.Base64;

/**
 * Transparent field-level encryption for sensitive PII columns (A4 / A04:2025
 * Cryptographic Failures). Uses AES-256-GCM (authenticated encryption, random
 * 96-bit IV per value) — a current, vetted algorithm, not ECB or anything
 * home-rolled. Stored form is {@code gcm:<base64(iv||ciphertext||tag)>} so a DB
 * dump visibly shows ciphertext, and legacy cleartext still round-trips.
 */
@Converter
public class CryptoConverter implements AttributeConverter<String, String> {

    private static final String TRANSFORM = "AES/GCM/NoPadding";
    private static final String PREFIX = "gcm:";
    private static final int IV_LEN = 12;      // 96-bit nonce
    private static final int TAG_BITS = 128;
    private static final SecureRandom RNG = new SecureRandom();

    @Override
    public String convertToDatabaseColumn(String attribute) {
        if (attribute == null || !CryptoKeyHolder.enabled) return attribute;
        try {
            byte[] iv = new byte[IV_LEN];
            RNG.nextBytes(iv);
            Cipher cipher = Cipher.getInstance(TRANSFORM);
            cipher.init(Cipher.ENCRYPT_MODE, CryptoKeyHolder.key, new GCMParameterSpec(TAG_BITS, iv));
            byte[] ct = cipher.doFinal(attribute.getBytes(StandardCharsets.UTF_8));
            byte[] out = new byte[iv.length + ct.length];
            System.arraycopy(iv, 0, out, 0, iv.length);
            System.arraycopy(ct, 0, out, iv.length, ct.length);
            return PREFIX + Base64.getEncoder().encodeToString(out);
        } catch (Exception e) {
            throw new IllegalStateException("Failed to encrypt sensitive field", e);
        }
    }

    @Override
    public String convertToEntityAttribute(String dbValue) {
        if (dbValue == null || !dbValue.startsWith(PREFIX)) return dbValue; // legacy cleartext
        if (!CryptoKeyHolder.enabled) {
            throw new IllegalStateException("Encrypted data present but security.pii.key is not configured");
        }
        try {
            byte[] all = Base64.getDecoder().decode(dbValue.substring(PREFIX.length()));
            byte[] iv = new byte[IV_LEN];
            System.arraycopy(all, 0, iv, 0, IV_LEN);
            Cipher cipher = Cipher.getInstance(TRANSFORM);
            cipher.init(Cipher.DECRYPT_MODE, CryptoKeyHolder.key, new GCMParameterSpec(TAG_BITS, iv));
            byte[] pt = cipher.doFinal(all, IV_LEN, all.length - IV_LEN);
            return new String(pt, StandardCharsets.UTF_8);
        } catch (Exception e) {
            throw new IllegalStateException("Failed to decrypt sensitive field", e);
        }
    }
}

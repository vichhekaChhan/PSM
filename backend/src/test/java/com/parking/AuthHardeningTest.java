package com.parking;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

/**
 * A2 — Authentication hardening: account lockout after repeated failures, and
 * server-side JWT revocation (logout actually invalidates the token).
 * Rate limiting is disabled in this context (see test application.properties);
 * it has its own {@link RateLimitTest}.
 */
@SpringBootTest
@AutoConfigureMockMvc
class AuthHardeningTest {

    @Autowired MockMvc mvc;
    @Autowired ObjectMapper json;

    private static final String REG    = "/api/v1/parking/auth/register";
    private static final String LOGIN  = "/api/v1/parking/auth/login";
    private static final String LOGOUT = "/api/v1/parking/auth/logout";

    private String register(String email) throws Exception {
        String body = "{\"fullName\":\"T U\",\"email\":\"" + email + "\",\"password\":\"password123\"}";
        String res = mvc.perform(post(REG).contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        return json.readTree(res).path("data").path("token").asText();
    }

    private int login(String email, String password) throws Exception {
        String body = "{\"email\":\"" + email + "\",\"password\":\"" + password + "\"}";
        return mvc.perform(post(LOGIN).contentType(MediaType.APPLICATION_JSON).content(body))
                .andReturn().getResponse().getStatus();
    }

    // ── A2: brute-force lockout ────────────────────────────────────────────────

    @Test
    void account_locksAfterRepeatedFailures_evenWithCorrectPasswordAfterwards() throws Exception {
        String email = "lockme@example.com";
        register(email);

        for (int i = 0; i < 5; i++) {
            assertThat(login(email, "wrong-password")).isEqualTo(401);
        }
        // Now locked: the *correct* password is refused until the lockout expires.
        assertThat(login(email, "password123")).isEqualTo(401);
    }

    // ── A2: logout revokes the token ───────────────────────────────────────────

    @Test
    void logout_revokesToken_soItCanNoLongerBeUsed() throws Exception {
        String token = register("revoke@example.com");
        String bearer = "Bearer " + token;

        // Works before logout.
        mvc.perform(get("/api/v1/parking/slots").header("Authorization", bearer))
                .andExpect(status().isOk());

        // Logout revokes it server-side.
        mvc.perform(post(LOGOUT).header("Authorization", bearer))
                .andExpect(status().isOk());

        // Same token is now rejected (default-deny; never reaches the controller).
        mvc.perform(get("/api/v1/parking/slots").header("Authorization", bearer))
                .andExpect(status().is4xxClientError());
    }

    @Test
    void freshToken_isAccepted() throws Exception {
        String token = register("fresh@example.com");
        mvc.perform(get("/api/v1/parking/slots").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk());
    }
}

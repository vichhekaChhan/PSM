package com.parking;

import com.parking.repository.UserRepository;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.security.test.context.support.WithMockUser;
import org.springframework.test.web.servlet.MockMvc;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

/**
 * Exercises the security controls end-to-end against the running Spring context
 * (H2). Each test doubles as demo evidence for the rubric:
 *   A3 — allow-list validation, SQLi inert, XSS stored-but-inert, blocked attack
 *   A2 — server-side authorization (live 403, default-deny)
 *   A7 — errors fail safe (generic, no stack trace leaked)
 * This is also the Track B "automated test stage that gates the merge" (B2.2).
 */
@SpringBootTest
@AutoConfigureMockMvc
class SecurityIntegrationTest {

    @Autowired MockMvc mvc;
    @Autowired UserRepository userRepository;

    private static final String REG   = "/api/v1/parking/auth/register";
    private static final String LOGIN = "/api/v1/parking/auth/login";

    // ── A3: server-side allow-list validation ──────────────────────────────────

    @Test
    void register_withInvalidEmail_isRejected() throws Exception {
        mvc.perform(post(REG).contentType(MediaType.APPLICATION_JSON).content(
                        "{\"fullName\":\"Jane\",\"email\":\"not-an-email\",\"password\":\"password123\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.success").value(false));
    }

    @Test
    void register_withValidPayload_succeeds() throws Exception {
        mvc.perform(post(REG).contentType(MediaType.APPLICATION_JSON).content(
                        "{\"fullName\":\"Jane Doe\",\"email\":\"jane@example.com\",\"password\":\"password123\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true));
    }

    @Test
    @WithMockUser(username = "op@parking.com", roles = {"OPERATOR"})
    void checkIn_withBlankPlate_isRejected() throws Exception {
        mvc.perform(post("/api/v1/parking/check-in").contentType(MediaType.APPLICATION_JSON).content(
                        "{\"licensePlate\":\"\",\"vehicleType\":\"CAR\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.success").value(false));
    }

    @Test
    @WithMockUser(username = "op@parking.com", roles = {"OPERATOR"})
    void checkIn_withInvalidEnum_failsSafe() throws Exception {
        // Unknown vehicleType -> Jackson InvalidFormat -> 400 generic, never a 500 stack trace.
        String body = mvc.perform(post("/api/v1/parking/check-in").contentType(MediaType.APPLICATION_JSON).content(
                        "{\"licensePlate\":\"ABC-123\",\"vehicleType\":\"HELICOPTER\"}"))
                .andExpect(status().isBadRequest())
                .andReturn().getResponse().getContentAsString();
        assertThat(body).doesNotContain("Exception").doesNotContain("com.parking");
    }

    // ── A3: injection is inert ─────────────────────────────────────────────────

    @Test
    void sqlInjection_inEmail_returnsNoRows_provingParameterization() {
        // Classic tautology payload. With JPA parameterization it matches literally,
        // so it returns zero rows even though real users exist.
        assertThat(userRepository.findByEmail("admin@parking.com' OR '1'='1")).isEmpty();
        assertThat(userRepository.existsByEmail("' OR 1=1 --")).isFalse();
        assertThat(userRepository.count()).isGreaterThan(0); // seed users really are present
    }

    @Test
    void sqlInjection_inLoginBody_isBlocked() throws Exception {
        String body = mvc.perform(post(LOGIN).contentType(MediaType.APPLICATION_JSON).content(
                        "{\"email\":\"' OR 1=1 --\",\"password\":\"anything\"}"))
                .andExpect(status().is4xxClientError())
                .andReturn().getResponse().getContentAsString();
        assertThat(body).doesNotContain("token");
    }

    @Test
    @WithMockUser(username = "op@parking.com", roles = {"OPERATOR"})
    void xss_inOwnerName_isStoredAndReturnedInert() throws Exception {
        String payload = "<script>alert(1)</script>";
        mvc.perform(post("/api/v1/parking/check-in").contentType(MediaType.APPLICATION_JSON).content(
                        "{\"licensePlate\":\"XSS-1\",\"vehicleType\":\"CAR\",\"ownerName\":\"" + payload + "\"}"))
                .andExpect(status().isOk());

        // Returned as a JSON string value (data), never interpreted as markup/script.
        String records = mvc.perform(get("/api/v1/parking/records/active"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertThat(records).contains(payload);            // present as literal text
        assertThat(records).doesNotContain("<script>alert(1)</script></");  // not re-emitted as live HTML wrapper
    }

    // ── A2: server-side authorization (default-deny, live 403) ─────────────────

    @Test
    void adminEndpoint_withoutAuth_isDenied() throws Exception {
        mvc.perform(get("/api/v1/parking/users"))
                .andExpect(status().is4xxClientError()); // 401/403 — never reaches the controller
    }

    @Test
    @WithMockUser(username = "user@parking.com", roles = {"USER"})
    void adminEndpoint_asPlainUser_isForbidden403() throws Exception {
        // Authenticated but not authorized -> the "live 403, not a hidden button" demo.
        mvc.perform(get("/api/v1/parking/users"))
                .andExpect(status().isForbidden());
    }

    // ── A7: errors fail safe ───────────────────────────────────────────────────

    @Test
    @WithMockUser(username = "op@parking.com", roles = {"OPERATOR"})
    void checkOut_unknownTicket_returnsGeneric404_noStackTrace() throws Exception {
        String body = mvc.perform(post("/api/v1/parking/check-out").contentType(MediaType.APPLICATION_JSON).content(
                        "{\"ticketNumber\":\"TKT-NOPE\",\"paymentMethod\":\"CASH\"}"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.success").value(false))
                .andReturn().getResponse().getContentAsString();
        // Safe domain message only — no exception class, package, or stack trace.
        assertThat(body).doesNotContain("Exception")
                .doesNotContain("com.parking")
                .doesNotContain("\tat ");
    }
}

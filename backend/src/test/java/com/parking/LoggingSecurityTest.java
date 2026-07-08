package com.parking;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.security.test.context.support.WithMockUser;
import org.springframework.test.web.servlet.MockMvc;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * A7 — the custom AuthenticationEntryPoint / AccessDeniedHandler return a
 * consistent, generic JSON body (no leak) and are logged as SECURITY events.
 */
@SpringBootTest
@AutoConfigureMockMvc
class LoggingSecurityTest {

    @Autowired MockMvc mvc;

    @Test
    void unauthenticated_getsGeneric401Json() throws Exception {
        String body = mvc.perform(get("/api/v1/parking/dashboard"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.success").value(false))
                .andExpect(jsonPath("$.message").value("Authentication required"))
                .andReturn().getResponse().getContentAsString();
        assertThat(body).doesNotContain("Exception").doesNotContain("com.parking");
    }

    @Test
    @WithMockUser(username = "user@parking.com", roles = {"USER"})
    void forbidden_getsGeneric403Json() throws Exception {
        mvc.perform(get("/api/v1/parking/users"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.success").value(false))
                .andExpect(jsonPath("$.message").value("Access denied"));
    }
}

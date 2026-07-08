package com.parking;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * A2 — brute-force rate limiting. Its own context with a tiny per-IP capacity so
 * the token bucket is exhausted deterministically and the next request gets 429.
 */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "security.ratelimit.enabled=true",
        "security.ratelimit.auth-capacity=3",
        "security.ratelimit.refill-minutes=1"
})
class RateLimitTest {

    @Autowired MockMvc mvc;

    @Test
    void authEndpoint_returns429_afterCapacityExceeded() throws Exception {
        String body = "{\"email\":\"nobody@example.com\",\"password\":\"whatever12\"}";

        // Capacity is 3: the first three are processed (401 for unknown user)…
        for (int i = 0; i < 3; i++) {
            mvc.perform(post("/api/v1/parking/auth/login")
                            .contentType(MediaType.APPLICATION_JSON).content(body))
                    .andExpect(status().is4xxClientError());
        }
        // …the fourth is throttled before it reaches the login logic.
        mvc.perform(post("/api/v1/parking/auth/login")
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isTooManyRequests());
    }
}

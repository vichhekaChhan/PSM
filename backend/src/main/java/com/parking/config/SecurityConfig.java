package com.parking.config;

import com.parking.exception.RestAccessDeniedHandler;
import com.parking.exception.RestAuthenticationEntryPoint;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.config.annotation.authentication.configuration.AuthenticationConfiguration;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.security.web.header.writers.ReferrerPolicyHeaderWriter.ReferrerPolicy;
import org.springframework.security.web.header.writers.StaticHeadersWriter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.util.Arrays;
import java.util.List;

@Configuration
@EnableWebSecurity
@EnableMethodSecurity
@RequiredArgsConstructor
public class SecurityConfig {

    private final JwtAuthFilter jwtAuthFilter;
    private final RateLimitFilter rateLimitFilter;
    private final RestAuthenticationEntryPoint authenticationEntryPoint;
    private final RestAccessDeniedHandler accessDeniedHandler;

    // Explicit allow-list of origins (A02 misconfiguration fix). Comma-separated,
    // env-driven; no more "*". allowCredentials=true requires explicit origins.
    @Value("${security.cors.allowed-origins:http://localhost:8080}")
    private String allowedOrigins;

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    @Bean
    public AuthenticationManager authenticationManager(AuthenticationConfiguration config)
            throws Exception {
        return config.getAuthenticationManager();
    }

    @Bean
    public CorsConfigurationSource corsConfigurationSource() {
        CorsConfiguration cors = new CorsConfiguration();
        cors.setAllowedOrigins(Arrays.stream(allowedOrigins.split(","))
                .map(String::trim).filter(s -> !s.isEmpty()).toList());
        cors.setAllowedMethods(List.of("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"));
        cors.setAllowedHeaders(List.of("Authorization", "Content-Type", "Accept"));
        cors.setAllowCredentials(true);
        cors.setMaxAge(3600L);
        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", cors);
        return source;
    }

    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        http
                .cors(cors -> cors.configurationSource(corsConfigurationSource()))
                .csrf(csrf -> csrf.disable()) // stateless JWT API; no cookies used for auth
                // Defense-in-depth response headers (A4 bonus, verified by DAST in Stage 5).
                .headers(headers -> headers
                        // Sensitive API responses must not be cached (ZAP 10049 fix).
                        .cacheControl(cache -> {})
                        // HSTS: force HTTPS for a year (only emitted over TLS).
                        .httpStrictTransportSecurity(hsts -> hsts
                                .includeSubDomains(true)
                                .maxAgeInSeconds(31_536_000))
                        // Clickjacking: this is a JSON API, deny all framing.
                        .frameOptions(frame -> frame.deny())
                        // MIME-sniffing off (X-Content-Type-Options: nosniff) is on by default.
                        .referrerPolicy(ref -> ref.policy(ReferrerPolicy.NO_REFERRER))
                        .contentSecurityPolicy(csp -> csp.policyDirectives(
                                "default-src 'none'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'"))
                        .addHeaderWriter(new StaticHeadersWriter(
                                "Permissions-Policy", "geolocation=(), microphone=(), camera=()"))
                )
                .authorizeHttpRequests(auth -> auth
                        .requestMatchers(
                                "/api/v1/parking/auth/**",
                                "/v3/api-docs",
                                "/v3/api-docs/**",
                                "/swagger-ui/**",
                                "/swagger-ui.html"
                        ).permitAll()

                        // Admin only
                        .requestMatchers("/api/admin/**").hasRole("ADMIN")
                        .requestMatchers("/api/v1/parking/users/**").hasRole("ADMIN")

                        // Admin + Operator
                        .requestMatchers("/api/v1/parking/check-in").hasAnyRole("ADMIN", "OPERATOR")
                        .requestMatchers("/api/v1/parking/check-out").hasAnyRole("ADMIN", "OPERATOR")
                        .requestMatchers("/api/v1/parking/records/**").hasAnyRole("ADMIN", "OPERATOR")
                        .requestMatchers("/api/v1/parking/dashboard").hasAnyRole("ADMIN", "OPERATOR")
                        .requestMatchers("/api/v1/parking/slots").hasAnyRole("ADMIN", "OPERATOR", "USER")
                        .requestMatchers("/api/v1/parking/slots/available").hasAnyRole("ADMIN", "OPERATOR", "USER")

                        // Authenticated users
                        .requestMatchers("/api/v1/parking/reservations/**").authenticated()
                        .anyRequest().authenticated())
                // A7: consistent, generic, logged responses for 401/403 (default-deny).
                .exceptionHandling(ex -> ex
                        .authenticationEntryPoint(authenticationEntryPoint)
                        .accessDeniedHandler(accessDeniedHandler))
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .addFilterBefore(jwtAuthFilter, UsernamePasswordAuthenticationFilter.class)
                // Rate limit runs before auth so floods are dropped early (A2 brute-force).
                .addFilterBefore(rateLimitFilter, JwtAuthFilter.class);

        return http.build();
    }
}

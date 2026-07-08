package com.parking.config;

import com.parking.service.TokenDenylistService;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.web.authentication.WebAuthenticationDetailsSource;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;

@Component
@RequiredArgsConstructor
public class JwtAuthFilter extends OncePerRequestFilter {

    private final JwtUtil jwtUtil;
    private final UserDetailsService userDetailsService;
    private final TokenDenylistService tokenDenylist;
    private static final Logger log = LoggerFactory.getLogger(JwtAuthFilter.class);

    @Override
    protected void doFilterInternal(
            HttpServletRequest request,
            HttpServletResponse response,
            FilterChain filterChain) throws ServletException, IOException {

        String authHeader = request.getHeader("Authorization");
        // Security-relevant event log: method/path/remote address only - never the token
        // itself or its contents, and no email until it's been validated (A7 / no secrets in logs)
        log.info("Incoming request {} {} from {} - Authorization header present: {}",
                request.getMethod(), request.getRequestURI(), request.getRemoteAddr(), authHeader != null);

        if (authHeader == null || !authHeader.startsWith("Bearer ")) {
            filterChain.doFilter(request, response);
            return;
        }

        String token = authHeader.substring(7);

        String email = null;
        String jti = null;
        try {
            email = jwtUtil.extractEmail(token);
            jti = jwtUtil.extractJti(token);
        } catch (Exception e) {
            log.warn("Failed to extract identity from JWT (invalid/expired token) from {}", request.getRemoteAddr());
        }

        // Reject tokens that were explicitly revoked at logout (A2).
        if (jti != null && tokenDenylist.isRevoked(jti)) {
            log.warn("SECURITY revoked JWT presented (jti={}) from {}", jti, request.getRemoteAddr());
            filterChain.doFilter(request, response);
            return;
        }

        if (email != null && SecurityContextHolder.getContext().getAuthentication() == null) {
            UserDetails userDetails = userDetailsService.loadUserByUsername(email);
            boolean valid = jwtUtil.isTokenValid(token, userDetails);

            if (valid) {
                UsernamePasswordAuthenticationToken authToken = new UsernamePasswordAuthenticationToken(
                        userDetails, null, userDetails.getAuthorities());
                authToken.setDetails(
                        new WebAuthenticationDetailsSource().buildDetails(request));
                SecurityContextHolder.getContext().setAuthentication(authToken);
                log.info("User {} authenticated via JWT", email);
            } else {
                log.warn("Invalid JWT presented for user {}", email);
            }
        }

        filterChain.doFilter(request, response);
    }
}

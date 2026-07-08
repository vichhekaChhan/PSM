package com.parking.service;

import com.parking.config.JwtUtil;
import com.parking.dto.AuthDTOs.*;
import com.parking.model.*;
import com.parking.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.authentication.*;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.Optional;


@Service
@RequiredArgsConstructor
public class AuthService {

    private static final Logger log = LoggerFactory.getLogger(AuthService.class);

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtUtil jwtUtil;
    private final AuthenticationManager authenticationManager;
    private final TokenDenylistService tokenDenylist;

    @Value("${security.lockout.max-attempts:5}")
    private int maxAttempts;

    @Value("${security.lockout.minutes:15}")
    private long lockoutMinutes;

    public AuthResponse register(RegisterRequest request) {
        if (userRepository.existsByEmail(request.getEmail())) {
            // Generic message - do not confirm/deny which emails are registered (enumeration protection)
            throw new RuntimeException("Registration failed. Please check your details and try again.");
        }

        User user = User.builder()
            .fullName(request.getFullName())
            .email(request.getEmail())
            .password(passwordEncoder.encode(request.getPassword()))
            // SECURITY: role is never taken from client input on the public registration
            // endpoint. Every self-registered account is a plain USER; only an existing
            // admin (via AdminController, which is @PreAuthorize("hasRole('ADMIN')")) can
            // create OPERATOR/ADMIN accounts. Previously this read request.getRole(),
            // which let anyone register as ROLE_ADMIN directly - a privilege escalation bug.
            .role(Role.ROLE_USER)
            .build();

        userRepository.save(user);
        String token = jwtUtil.generateToken(user);

        return AuthResponse.builder()
            .token(token)
            .email(user.getEmail())
            .fullName(user.getFullName())
            .role(user.getRole().name())
            .message("Registration successful")
            .build();
    }

    public AuthResponse login(LoginRequest request) {
        Optional<User> maybeUser = userRepository.findByEmail(request.getEmail());
        try {
            authenticationManager.authenticate(
                new UsernamePasswordAuthenticationToken(request.getEmail(), request.getPassword()));
        } catch (AuthenticationException ex) {
            // Only count wrong-password attempts; a LockedException just means the
            // lockout is already active (don't keep extending it here).
            if (ex instanceof BadCredentialsException) {
                maybeUser.ifPresent(this::recordFailedLogin);
            }
            log.warn("SECURITY login failure for email={} ({})", request.getEmail(), ex.getClass().getSimpleName());
            throw ex; // handled generically by AuthController / GlobalExceptionHandler
        }

        User user = maybeUser.orElseThrow(() -> new BadCredentialsException("Invalid email or password"));
        resetLockout(user);
        String token = jwtUtil.generateToken(user);
        log.info("SECURITY login success for email={}", user.getEmail());

        return AuthResponse.builder()
            .token(token)
            .email(user.getEmail())
            .fullName(user.getFullName())
            .role(user.getRole().name())
            .message("Login successful")
            .build();
    }

    /** Revoke the caller's current token (A2: logout that actually invalidates). */
    public void logout(String bearerToken) {
        if (bearerToken == null || !bearerToken.startsWith("Bearer ")) return;
        String token = bearerToken.substring(7);
        try {
            tokenDenylist.revoke(jwtUtil.extractJti(token), jwtUtil.extractExpiration(token));
        } catch (Exception ignored) {
            // An unparseable/expired token needs no revocation.
        }
    }

    private void recordFailedLogin(User user) {
        int attempts = user.getFailedLoginAttempts() + 1;
        user.setFailedLoginAttempts(attempts);
        if (attempts >= maxAttempts) {
            user.setLockedUntil(LocalDateTime.now().plusMinutes(lockoutMinutes));
            log.warn("SECURITY account locked after {} failed attempts: email={} until={}",
                    attempts, user.getEmail(), user.getLockedUntil());
        }
        userRepository.save(user);
    }

    private void resetLockout(User user) {
        if (user.getFailedLoginAttempts() != 0 || user.getLockedUntil() != null) {
            user.setFailedLoginAttempts(0);
            user.setLockedUntil(null);
            userRepository.save(user);
        }
    }
}

package com.parking.controller;

import com.parking.dto.AuthDTOs.*;
import com.parking.dto.ParkingDTOs.ApiResponse;
import com.parking.service.AuthService;
import com.parking.service.LoginAttemptMonitor;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.slf4j.MDC;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/v1/parking/auth")
@RequiredArgsConstructor
public class AuthController {

    private static final Logger log = LoggerFactory.getLogger(AuthController.class);
    private final AuthService authService;
    private final LoginAttemptMonitor loginMonitor;

    private static String clientIp(HttpServletRequest req) {
        String fwd = req.getHeader("X-Forwarded-For");
        return (fwd != null && !fwd.isBlank()) ? fwd.split(",")[0].trim() : req.getRemoteAddr();
    }

    @PostMapping("/register")
    public ResponseEntity<ApiResponse<AuthResponse>> register(
            @Valid @RequestBody RegisterRequest request) {
        try {
            AuthResponse res = authService.register(request);
            return ResponseEntity.ok(ApiResponse.success(res, res.getMessage()));
        } catch (Exception e) {
            // Log full detail server-side only; never send internals to the client (A7)
            log.warn("Registration failed for email={}: {}", request.getEmail(), e.getMessage());
            return ResponseEntity.badRequest()
                    .body(ApiResponse.error("Registration failed. Please check your details and try again."));
        }
    }

    @PostMapping("/login")
    public ResponseEntity<ApiResponse<AuthResponse>> login(
            @Valid @RequestBody LoginRequest request, HttpServletRequest http) {
        String ip = clientIp(http);
        try {
            AuthResponse res = authService.login(request);
            loginMonitor.reset(ip);
            try {
                MDC.put("event", "login_success");
                MDC.put("clientIp", ip);
                MDC.put("user", request.getEmail());
                log.info("SECURITY login success");
            } finally {
                MDC.clear();
            }
            return ResponseEntity.ok(ApiResponse.success(res, res.getMessage()));
        } catch (Exception e) {
            // Generic message regardless of cause (unknown email vs wrong password) -
            // prevents user enumeration via response differences (A2 brute-force/enum protection)
            loginMonitor.recordFailure(ip, request.getEmail());
            try {
                MDC.put("event", "login_failure");
                MDC.put("clientIp", ip);
                MDC.put("user", request.getEmail());
                log.warn("SECURITY login failure");
            } finally {
                MDC.clear();
            }
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(ApiResponse.error("Invalid email or password"));
        }
    }

    @PostMapping("/logout")
    public ResponseEntity<ApiResponse<Void>> logout(
            @RequestHeader(value = "Authorization", required = false) String authorization) {
        // Revokes the presented token server-side (A2). Idempotent + generic response.
        authService.logout(authorization);
        return ResponseEntity.ok(ApiResponse.success(null, "Logged out"));
    }

    // Turns bean-validation failures (@NotBlank, @Email, @Size, etc.) into a clean
    // 400 response instead of a raw Spring stack trace (A7: fail safe, generic to user)
    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ApiResponse<Void>> handleValidation(MethodArgumentNotValidException ex) {
        String message = ex.getBindingResult().getFieldErrors().stream()
                .findFirst()
                .map(err -> err.getField() + ": " + err.getDefaultMessage())
                .orElse("Invalid request");
        return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(ApiResponse.error(message));
    }
}

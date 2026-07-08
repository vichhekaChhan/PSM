package com.parking.exception;

import com.parking.dto.ParkingDTOs.ApiResponse;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.ConstraintViolationException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.core.AuthenticationException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;

/**
 * Central, fail-safe error handling (A7 / A10:2025 Mishandling of Exceptional
 * Conditions). Two rules:
 *   1. The client only ever sees a short, generic, non-leaking message.
 *   2. The full exception (type, message, stack trace) is logged server-side.
 *
 * Expected domain problems ({@link BusinessException}) carry a safe message and
 * their own status. Everything unexpected collapses to a generic 500 so stack
 * traces, SQL, class names, and framework internals never reach the user.
 */
@RestControllerAdvice
public class GlobalExceptionHandler {

    private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

    private static final String GENERIC_500 = "An unexpected error occurred. Please try again later.";

    // ── Bean-validation failures on @Valid @RequestBody (A3 allow-list rejections) ──
    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ApiResponse<Void>> handleBodyValidation(
            MethodArgumentNotValidException ex, HttpServletRequest req) {
        String msg = ex.getBindingResult().getFieldErrors().stream()
                .findFirst()
                .map(e -> e.getField() + ": " + e.getDefaultMessage())
                .orElse("Invalid request");
        log.warn("Validation rejected {} {} -> {}", req.getMethod(), req.getRequestURI(), msg);
        return ResponseEntity.badRequest().body(ApiResponse.error(msg));
    }

    // ── @RequestParam / @PathVariable constraint violations ──
    @ExceptionHandler(ConstraintViolationException.class)
    public ResponseEntity<ApiResponse<Void>> handleConstraint(
            ConstraintViolationException ex, HttpServletRequest req) {
        log.warn("Constraint violation {} {} -> {}", req.getMethod(), req.getRequestURI(), ex.getMessage());
        return ResponseEntity.badRequest().body(ApiResponse.error("Invalid request parameters"));
    }

    // ── Malformed JSON or an invalid enum value in the body ──
    @ExceptionHandler(HttpMessageNotReadableException.class)
    public ResponseEntity<ApiResponse<Void>> handleUnreadable(
            HttpMessageNotReadableException ex, HttpServletRequest req) {
        log.warn("Malformed request body on {} {}: {}", req.getMethod(), req.getRequestURI(), ex.getMessage());
        return ResponseEntity.badRequest().body(ApiResponse.error("Malformed or invalid request body"));
    }

    // ── Wrong type in a query/path parameter, or an out-of-range enum/number ──
    @ExceptionHandler({ MethodArgumentTypeMismatchException.class, IllegalArgumentException.class })
    public ResponseEntity<ApiResponse<Void>> handleBadArgument(
            Exception ex, HttpServletRequest req) {
        log.warn("Bad argument on {} {}: {}", req.getMethod(), req.getRequestURI(), ex.getMessage());
        return ResponseEntity.badRequest().body(ApiResponse.error("Invalid value provided"));
    }

    // ── Expected domain errors: safe message + intended status ──
    @ExceptionHandler(BusinessException.class)
    public ResponseEntity<ApiResponse<Void>> handleBusiness(
            BusinessException ex, HttpServletRequest req) {
        log.info("Business rule on {} {}: {}", req.getMethod(), req.getRequestURI(), ex.getMessage());
        return ResponseEntity.status(ex.getStatus()).body(ApiResponse.error(ex.getMessage()));
    }

    // ── Authorization denied by method security (@PreAuthorize) → generic 403 ──
    @ExceptionHandler(AccessDeniedException.class)
    public ResponseEntity<ApiResponse<Void>> handleAccessDenied(
            AccessDeniedException ex, HttpServletRequest req) {
        log.warn("SECURITY access-control denial on {} {}: {}", req.getMethod(), req.getRequestURI(), ex.getMessage());
        return ResponseEntity.status(HttpStatus.FORBIDDEN).body(ApiResponse.error("Access denied"));
    }

    // ── Authentication failure → generic 401 (no user-enumeration signal) ──
    @ExceptionHandler(AuthenticationException.class)
    public ResponseEntity<ApiResponse<Void>> handleAuthentication(
            AuthenticationException ex, HttpServletRequest req) {
        log.warn("SECURITY authentication failure on {} {}: {}", req.getMethod(), req.getRequestURI(), ex.getMessage());
        return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(ApiResponse.error("Invalid email or password"));
    }

    // ── Anything else: log everything, tell the user nothing specific ──
    @ExceptionHandler(Exception.class)
    public ResponseEntity<ApiResponse<Void>> handleUnexpected(
            Exception ex, HttpServletRequest req) {
        // Full detail (including stack trace) stays server-side only.
        log.error("Unhandled exception on {} {}", req.getMethod(), req.getRequestURI(), ex);
        return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR).body(ApiResponse.error(GENERIC_500));
    }
}

package com.parking.exception;

import org.springframework.http.HttpStatus;

/**
 * Thrown for expected, domain-level problems (slot taken, ticket unknown, etc.).
 * Its message is safe to return to the client. Anything that is NOT a
 * BusinessException is treated as unexpected by {@link GlobalExceptionHandler}
 * and collapsed into a generic 500 so internal details never leak (A7).
 */
public class BusinessException extends RuntimeException {

    private final HttpStatus status;

    public BusinessException(String message) {
        this(message, HttpStatus.BAD_REQUEST);
    }

    public BusinessException(String message, HttpStatus status) {
        super(message);
        this.status = status;
    }

    public HttpStatus getStatus() {
        return status;
    }

    /** Convenience for "X not found" cases. */
    public static BusinessException notFound(String message) {
        return new BusinessException(message, HttpStatus.NOT_FOUND);
    }

    /** Convenience for conflicts (already parked, already exists, …). */
    public static BusinessException conflict(String message) {
        return new BusinessException(message, HttpStatus.CONFLICT);
    }
}

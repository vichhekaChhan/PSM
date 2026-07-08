package com.parking.dto;

import com.parking.model.*;
import jakarta.validation.constraints.*;
import lombok.*;
import java.math.BigDecimal;
import java.time.LocalDateTime;

public class ParkingDTOs {

    // Shared allow-list patterns. Server-side validation only — client checks do
    // not count (A3 / A05:2025 Injection). Anything not matching is rejected 400.
    private static final String PLATE   = "^[A-Za-z0-9][A-Za-z0-9 -]{0,14}$";
    private static final String SLOT    = "^[A-Za-z0-9-]{1,10}$";
    private static final String PHONE   = "^\\+?[0-9 ()-]{7,20}$";
    private static final String CODE    = "^[A-Za-z0-9-]{3,40}$";

    // ─── Request DTOs ───────────────────────────────────────────────────────────

    @Data @NoArgsConstructor @AllArgsConstructor @Builder
    public static class CheckInRequest {
        @NotBlank(message = "License plate is required")
        @Pattern(regexp = PLATE, message = "License plate must be 1–15 letters, digits, spaces or hyphens")
        private String licensePlate;

        @Pattern(regexp = SLOT, message = "Slot number format is invalid")
        private String slotNumber;

        private Vehicle.VehicleType vehicleType; // enum: invalid value -> 400 via message converter

        @Size(max = 100, message = "Owner name must be at most 100 characters")
        private String ownerName;

        @Pattern(regexp = PHONE, message = "Owner phone format is invalid")
        private String ownerPhone;
    }

    @Data @NoArgsConstructor @AllArgsConstructor @Builder
    public static class CheckOutRequest {
        @NotBlank(message = "Ticket number is required")
        @Pattern(regexp = CODE, message = "Ticket number format is invalid")
        private String ticketNumber;

        private ParkingRecord.PaymentMethod paymentMethod; // enum
    }

    @Data @NoArgsConstructor @AllArgsConstructor @Builder
    public static class CreateSlotRequest {
        @NotBlank(message = "Slot number is required")
        @Pattern(regexp = SLOT, message = "Slot number format is invalid")
        private String slotNumber;

        private ParkingSlot.SlotType slotType; // enum

        @NotBlank(message = "Floor is required")
        @Size(max = 10, message = "Floor must be at most 10 characters")
        private String floor;

        @NotBlank(message = "Zone is required")
        @Size(max = 10, message = "Zone must be at most 10 characters")
        private String zone;

        @NotNull(message = "Hourly rate is required")
        @DecimalMin(value = "0.0", message = "Hourly rate cannot be negative")
        @DecimalMax(value = "1000.0", message = "Hourly rate is unreasonably high")
        private Double hourlyRate;
    }

    @Data @NoArgsConstructor @AllArgsConstructor @Builder
    public static class ReservationRequest {
        @NotBlank(message = "License plate is required")
        @Pattern(regexp = PLATE, message = "License plate format is invalid")
        private String licensePlate;

        @NotBlank(message = "Slot number is required")
        @Pattern(regexp = SLOT, message = "Slot number format is invalid")
        private String slotNumber;

        @NotNull(message = "Reservation start is required")
        @FutureOrPresent(message = "Reservation start cannot be in the past")
        private LocalDateTime reservedFrom;

        @NotNull(message = "Reservation end is required")
        @Future(message = "Reservation end must be in the future")
        private LocalDateTime reservedUntil;

        @Size(max = 100, message = "Owner name must be at most 100 characters")
        private String ownerName;

        @Pattern(regexp = PHONE, message = "Owner phone format is invalid")
        private String ownerPhone;
    }

    @Data @NoArgsConstructor @AllArgsConstructor @Builder
    public static class VehicleRequest {
        @NotBlank(message = "License plate is required")
        @Pattern(regexp = PLATE, message = "License plate format is invalid")
        private String licensePlate;

        private Vehicle.VehicleType vehicleType;

        @Size(max = 100, message = "Owner name must be at most 100 characters")
        private String ownerName;

        @Pattern(regexp = PHONE, message = "Owner phone format is invalid")
        private String ownerPhone;

        @Email(message = "Owner email must be a valid address")
        @Size(max = 150, message = "Owner email must be at most 150 characters")
        private String ownerEmail;

        @Size(max = 40, message = "Vehicle color must be at most 40 characters")
        private String vehicleColor;

        @Size(max = 60, message = "Vehicle model must be at most 60 characters")
        private String vehicleModel;
    }

    // ─── Response DTOs ──────────────────────────────────────────────────────────

    @Data @NoArgsConstructor @AllArgsConstructor @Builder
    public static class SlotResponse {
        private Long id;
        private String slotNumber;
        private String slotType;
        private String status;
        private String floor;
        private String zone;
        private Double hourlyRate;
        private LocalDateTime updatedAt;
    }

    @Data @NoArgsConstructor @AllArgsConstructor @Builder
    public static class CheckInResponse {
        private String ticketNumber;
        private String slotNumber;
        private String licensePlate;
        private LocalDateTime entryTime;
        private Double hourlyRate;
        private String message;
    }

    @Data @NoArgsConstructor @AllArgsConstructor @Builder
    public static class CheckOutResponse {
        private String ticketNumber;
        private String slotNumber;
        private String licensePlate;
        private LocalDateTime entryTime;
        private LocalDateTime exitTime;
        private Long durationMinutes;
        private BigDecimal totalAmount;
        private String paymentStatus;
        private String message;
    }

    @Data @NoArgsConstructor @AllArgsConstructor @Builder
    public static class DashboardStats {
        private Long totalSlots;
        private Long availableSlots;
        private Long occupiedSlots;
        private Long reservedSlots;
        private Long maintenanceSlots;
        private BigDecimal todayRevenue;
        private Long todayEntries;
        private Long currentlyParked;
        private Double occupancyRate;
    }

    @Data @NoArgsConstructor @AllArgsConstructor @Builder
    public static class ParkingRecordResponse {
        private Long id;
        private String ticketNumber;
        private String slotNumber;
        private String licensePlate;
        private String ownerName;
        private LocalDateTime entryTime;
        private LocalDateTime exitTime;
        private Long durationMinutes;
        private BigDecimal totalAmount;
        private String paymentStatus;
        private String paymentMethod;
    }

    @Data @NoArgsConstructor @AllArgsConstructor @Builder
    public static class ReservationResponse {
        private Long id;
        private String confirmationCode;
        private String slotNumber;
        private String licensePlate;
        private LocalDateTime reservedFrom;
        private LocalDateTime reservedUntil;
        private String status;
    }

    @Data @NoArgsConstructor @AllArgsConstructor @Builder
    public static class ApiResponse<T> {
        private boolean success;
        private String message;
        private T data;

        public static <T> ApiResponse<T> success(T data, String message) {
            return ApiResponse.<T>builder().success(true).message(message).data(data).build();
        }

        public static <T> ApiResponse<T> error(String message) {
            return ApiResponse.<T>builder().success(false).message(message).build();
        }
    }
}

package com.parking.controller;

import com.parking.dto.ParkingDTOs.*;
import com.parking.service.ParkingService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@RestController
@RequestMapping("/api/v1/parking")
@RequiredArgsConstructor
public class ParkingController {

    private final ParkingService parkingService;

    // Business/validation errors are thrown (BusinessException / bean-validation)
    // and handled centrally by GlobalExceptionHandler — controllers no longer
    // catch Exception and echo e.getMessage() back to the client (A7: no leakage).

    // ─── Dashboard ─────────────────────────────────────────────────────────────

    @GetMapping("/dashboard")
    public ResponseEntity<ApiResponse<DashboardStats>> getDashboard() {
        return ResponseEntity.ok(ApiResponse.success(parkingService.getDashboardStats(), "Dashboard data retrieved"));
    }

    // ─── Slots ─────────────────────────────────────────────────────────────────

    @GetMapping("/slots")
    public ResponseEntity<ApiResponse<List<SlotResponse>>> getAllSlots() {
        return ResponseEntity.ok(ApiResponse.success(parkingService.getAllSlots(), "Slots retrieved"));
    }

    @GetMapping("/slots/available")
    public ResponseEntity<ApiResponse<List<SlotResponse>>> getAvailableSlots() {
        return ResponseEntity.ok(ApiResponse.success(parkingService.getAvailableSlots(), "Available slots retrieved"));
    }

    @PostMapping("/slots")
    public ResponseEntity<ApiResponse<SlotResponse>> createSlot(@Valid @RequestBody CreateSlotRequest request) {
        return ResponseEntity.ok(ApiResponse.success(parkingService.createSlot(request), "Slot created successfully"));
    }

    @PatchMapping("/slots/{id}/status")
    public ResponseEntity<ApiResponse<SlotResponse>> updateSlotStatus(
            @PathVariable Long id,
            @RequestParam String status) {
        return ResponseEntity
                .ok(ApiResponse.success(parkingService.updateSlotStatus(id, status), "Slot status updated"));
    }

    // ─── Check-In / Check-Out ─────────────────────────────────────────────────

    @PostMapping("/check-in")
    public ResponseEntity<ApiResponse<CheckInResponse>> checkIn(@Valid @RequestBody CheckInRequest request) {
        return ResponseEntity.ok(ApiResponse.success(parkingService.checkIn(request), "Check-in successful"));
    }

    @PostMapping("/check-out")
    public ResponseEntity<ApiResponse<CheckOutResponse>> checkOut(@Valid @RequestBody CheckOutRequest request) {
        return ResponseEntity.ok(ApiResponse.success(parkingService.checkOut(request), "Check-out successful"));
    }

    // ─── Records ──────────────────────────────────────────────────────────────

    @GetMapping("/records")
    public ResponseEntity<ApiResponse<List<ParkingRecordResponse>>> getAllRecords() {
        return ResponseEntity.ok(ApiResponse.success(parkingService.getAllRecords(), "Records retrieved"));
    }

    @GetMapping("/records/active")
    public ResponseEntity<ApiResponse<List<ParkingRecordResponse>>> getActiveRecords() {
        return ResponseEntity.ok(ApiResponse.success(parkingService.getActiveRecords(), "Active records retrieved"));
    }

    @GetMapping("/records/ticket/{ticketNumber}")
    public ResponseEntity<ApiResponse<ParkingRecordResponse>> getRecordByTicket(@PathVariable String ticketNumber) {
        return ResponseEntity
                .ok(ApiResponse.success(parkingService.getRecordByTicket(ticketNumber), "Record retrieved"));
    }

    // ─── Reservations ─────────────────────────────────────────────────────────

    @PostMapping("/reservations")
    public ResponseEntity<ApiResponse<ReservationResponse>> createReservation(
            @Valid @RequestBody ReservationRequest request) {
        return ResponseEntity.ok(ApiResponse.success(parkingService.createReservation(request), "Reservation created"));
    }

    @DeleteMapping("/reservations/{code}")
    public ResponseEntity<ApiResponse<Void>> cancelReservation(@PathVariable String code) {
        parkingService.cancelReservation(code);
        return ResponseEntity.ok(ApiResponse.success(null, "Reservation cancelled"));
    }
}

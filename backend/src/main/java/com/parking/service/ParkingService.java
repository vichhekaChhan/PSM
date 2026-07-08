package com.parking.service;

import com.parking.dto.ParkingDTOs.*;
import com.parking.exception.BusinessException;
import com.parking.model.*;
import com.parking.repository.*;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.*;
import java.util.*;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class ParkingService {

    private final ParkingSlotRepository slotRepo;
    private final VehicleRepository vehicleRepo;
    private final ParkingRecordRepository recordRepo;
    private final ReservationRepository reservationRepo;

    // ─── Check-In ─────────────────────────────────────────────────────────────

    @Transactional
    public CheckInResponse checkIn(CheckInRequest req) {
        // Find or create vehicle
        Vehicle vehicle = vehicleRepo.findByLicensePlate(req.getLicensePlate())
            .orElseGet(() -> vehicleRepo.save(Vehicle.builder()
                .licensePlate(req.getLicensePlate().toUpperCase())
                .vehicleType(req.getVehicleType() != null ? req.getVehicleType() : Vehicle.VehicleType.CAR)
                .ownerName(req.getOwnerName())
                .ownerPhone(req.getOwnerPhone())
                .build()));

        // Check if vehicle already parked
        recordRepo.findByVehicleIdAndExitTimeIsNull(vehicle.getId())
            .ifPresent(r -> { throw BusinessException.conflict("Vehicle already parked (Ticket: " + r.getTicketNumber() + ")"); });

        // Find slot
        ParkingSlot slot;
        if (req.getSlotNumber() != null && !req.getSlotNumber().isBlank()) {
            slot = slotRepo.findBySlotNumber(req.getSlotNumber().toUpperCase())
                .orElseThrow(() -> BusinessException.notFound("Slot not found: " + req.getSlotNumber()));
            if (slot.getStatus() != ParkingSlot.SlotStatus.AVAILABLE)
                throw BusinessException.conflict("Slot " + req.getSlotNumber() + " is not available");
        } else {
            // Auto-assign first available slot
            slot = slotRepo.findByStatus(ParkingSlot.SlotStatus.AVAILABLE).stream()
                .findFirst()
                .orElseThrow(() -> BusinessException.conflict("No available slots"));
        }

        // Create parking record
        String ticket = "TKT-" + System.currentTimeMillis();
        ParkingRecord record = ParkingRecord.builder()
            .parkingSlot(slot)
            .vehicle(vehicle)
            .entryTime(LocalDateTime.now())
            .paymentStatus(ParkingRecord.PaymentStatus.PENDING)
            .ticketNumber(ticket)
            .build();
        recordRepo.save(record);

        // Mark slot as occupied
        slot.setStatus(ParkingSlot.SlotStatus.OCCUPIED);
        slotRepo.save(slot);

        return CheckInResponse.builder()
            .ticketNumber(ticket)
            .slotNumber(slot.getSlotNumber())
            .licensePlate(vehicle.getLicensePlate())
            .entryTime(record.getEntryTime())
            .hourlyRate(slot.getHourlyRate())
            .message("Check-in successful")
            .build();
    }

    // ─── Check-Out ────────────────────────────────────────────────────────────

    @Transactional
    public CheckOutResponse checkOut(CheckOutRequest req) {
        ParkingRecord record = recordRepo.findByTicketNumber(req.getTicketNumber())
            .orElseThrow(() -> BusinessException.notFound("Ticket not found: " + req.getTicketNumber()));

        if (record.getExitTime() != null)
            throw BusinessException.conflict("Vehicle already checked out");

        LocalDateTime exitTime = LocalDateTime.now();
        long minutes = Duration.between(record.getEntryTime(), exitTime).toMinutes();
        double hours = Math.ceil(minutes / 60.0);
        double rate = record.getParkingSlot().getHourlyRate() != null ? record.getParkingSlot().getHourlyRate() : 2.0;
        BigDecimal amount = BigDecimal.valueOf(hours * rate).setScale(2, RoundingMode.HALF_UP);

        record.setExitTime(exitTime);
        record.setDurationMinutes(minutes);
        record.setTotalAmount(amount);
        record.setPaymentStatus(ParkingRecord.PaymentStatus.PAID);
        record.setPaymentMethod(req.getPaymentMethod() != null ? req.getPaymentMethod() : ParkingRecord.PaymentMethod.CASH);
        recordRepo.save(record);

        ParkingSlot slot = record.getParkingSlot();
        slot.setStatus(ParkingSlot.SlotStatus.AVAILABLE);
        slotRepo.save(slot);

        return CheckOutResponse.builder()
            .ticketNumber(record.getTicketNumber())
            .slotNumber(slot.getSlotNumber())
            .licensePlate(record.getVehicle().getLicensePlate())
            .entryTime(record.getEntryTime())
            .exitTime(exitTime)
            .durationMinutes(minutes)
            .totalAmount(amount)
            .paymentStatus("PAID")
            .message("Check-out successful. Amount: $" + amount)
            .build();
    }

    // ─── Dashboard Stats ──────────────────────────────────────────────────────

    public DashboardStats getDashboardStats() {
        long total = slotRepo.count();
        long available = slotRepo.countByStatus(ParkingSlot.SlotStatus.AVAILABLE);
        long occupied = slotRepo.countByStatus(ParkingSlot.SlotStatus.OCCUPIED);
        long reserved = slotRepo.countByStatus(ParkingSlot.SlotStatus.RESERVED);
        long maintenance = slotRepo.countByStatus(ParkingSlot.SlotStatus.MAINTENANCE);

        LocalDateTime todayStart = LocalDate.now().atStartOfDay();
        LocalDateTime now = LocalDateTime.now();

        BigDecimal todayRevenue = recordRepo.getTotalRevenue(todayStart, now);
        Long todayEntries = recordRepo.countByEntryTimeBetween(todayStart, now);

        double occupancyRate = total > 0 ? ((double) occupied / total) * 100 : 0;

        return DashboardStats.builder()
            .totalSlots(total)
            .availableSlots(available)
            .occupiedSlots(occupied)
            .reservedSlots(reserved)
            .maintenanceSlots(maintenance)
            .todayRevenue(todayRevenue != null ? todayRevenue : BigDecimal.ZERO)
            .todayEntries(todayEntries != null ? todayEntries : 0L)
            .currentlyParked(occupied)
            .occupancyRate(Math.round(occupancyRate * 100.0) / 100.0)
            .build();
    }

    // ─── Slots ────────────────────────────────────────────────────────────────

    public List<SlotResponse> getAllSlots() {
        return slotRepo.findAll().stream().map(this::toSlotResponse).collect(Collectors.toList());
    }

    public List<SlotResponse> getAvailableSlots() {
        return slotRepo.findByStatus(ParkingSlot.SlotStatus.AVAILABLE)
            .stream().map(this::toSlotResponse).collect(Collectors.toList());
    }

    @Transactional
    public SlotResponse createSlot(CreateSlotRequest req) {
        if (slotRepo.findBySlotNumber(req.getSlotNumber().toUpperCase()).isPresent())
            throw BusinessException.conflict("Slot already exists: " + req.getSlotNumber());

        ParkingSlot slot = ParkingSlot.builder()
            .slotNumber(req.getSlotNumber().toUpperCase())
            .slotType(req.getSlotType() != null ? req.getSlotType() : ParkingSlot.SlotType.REGULAR)
            .status(ParkingSlot.SlotStatus.AVAILABLE)
            .floor(req.getFloor())
            .zone(req.getZone())
            .hourlyRate(req.getHourlyRate() != null ? req.getHourlyRate() : 2.0)
            .build();
        return toSlotResponse(slotRepo.save(slot));
    }

    @Transactional
    public SlotResponse updateSlotStatus(Long slotId, String status) {
        ParkingSlot slot = slotRepo.findById(slotId)
            .orElseThrow(() -> BusinessException.notFound("Slot not found"));
        slot.setStatus(parseSlotStatus(status));
        return toSlotResponse(slotRepo.save(slot));
    }

    // ─── Records ──────────────────────────────────────────────────────────────

    public List<ParkingRecordResponse> getActiveRecords() {
        return recordRepo.findByExitTimeIsNull().stream()
            .map(this::toRecordResponse).collect(Collectors.toList());
    }

    public List<ParkingRecordResponse> getAllRecords() {
        return recordRepo.findAll().stream()
            .map(this::toRecordResponse).collect(Collectors.toList());
    }

    public ParkingRecordResponse getRecordByTicket(String ticket) {
        return recordRepo.findByTicketNumber(ticket)
            .map(this::toRecordResponse)
            .orElseThrow(() -> BusinessException.notFound("Ticket not found: " + ticket));
    }

    // ─── Reservations ─────────────────────────────────────────────────────────

    @Transactional
    public ReservationResponse createReservation(ReservationRequest req) {
        Vehicle vehicle = vehicleRepo.findByLicensePlate(req.getLicensePlate())
            .orElseGet(() -> vehicleRepo.save(Vehicle.builder()
                .licensePlate(req.getLicensePlate().toUpperCase())
                .vehicleType(Vehicle.VehicleType.CAR)
                .ownerName(req.getOwnerName())
                .ownerPhone(req.getOwnerPhone())
                .build()));

        ParkingSlot slot = slotRepo.findBySlotNumber(req.getSlotNumber().toUpperCase())
            .orElseThrow(() -> BusinessException.notFound("Slot not found"));

        if (slot.getStatus() != ParkingSlot.SlotStatus.AVAILABLE)
            throw BusinessException.conflict("Slot not available for reservation");

        String code = "RES-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase();
        Reservation reservation = Reservation.builder()
            .parkingSlot(slot)
            .vehicle(vehicle)
            .reservedFrom(req.getReservedFrom())
            .reservedUntil(req.getReservedUntil())
            .status(Reservation.ReservationStatus.ACTIVE)
            .confirmationCode(code)
            .build();
        reservationRepo.save(reservation);

        slot.setStatus(ParkingSlot.SlotStatus.RESERVED);
        slotRepo.save(slot);

        return toReservationResponse(reservation);
    }

    @Transactional
    public void cancelReservation(String confirmationCode) {
        Reservation reservation = reservationRepo.findByConfirmationCode(confirmationCode)
            .orElseThrow(() -> BusinessException.notFound("Reservation not found"));

        reservation.setStatus(Reservation.ReservationStatus.CANCELLED);
        reservationRepo.save(reservation);

        ParkingSlot slot = reservation.getParkingSlot();
        slot.setStatus(ParkingSlot.SlotStatus.AVAILABLE);
        slotRepo.save(slot);
    }

    // ─── Scheduled: expire reservations ──────────────────────────────────────

    @Scheduled(fixedRate = 60000)
    @Transactional
    public void expireReservations() {
        List<Reservation> expired = reservationRepo.findExpiredReservations(LocalDateTime.now());
        for (Reservation r : expired) {
            r.setStatus(Reservation.ReservationStatus.EXPIRED);
            reservationRepo.save(r);
            ParkingSlot slot = r.getParkingSlot();
            if (slot.getStatus() == ParkingSlot.SlotStatus.RESERVED) {
                slot.setStatus(ParkingSlot.SlotStatus.AVAILABLE);
                slotRepo.save(slot);
            }
        }
    }

    // ─── Helpers ──────────────────────────────────────────────────────────────

    /** Allow-list parse of a slot status string; unknown values become a safe 400. */
    private ParkingSlot.SlotStatus parseSlotStatus(String status) {
        try {
            return ParkingSlot.SlotStatus.valueOf(status.trim().toUpperCase());
        } catch (IllegalArgumentException | NullPointerException e) {
            throw new BusinessException("Invalid slot status. Allowed: AVAILABLE, OCCUPIED, RESERVED, MAINTENANCE");
        }
    }

    // ─── Mappers ──────────────────────────────────────────────────────────────

    private SlotResponse toSlotResponse(ParkingSlot s) {
        return SlotResponse.builder()
            .id(s.getId()).slotNumber(s.getSlotNumber())
            .slotType(s.getSlotType().name()).status(s.getStatus().name())
            .floor(s.getFloor()).zone(s.getZone())
            .hourlyRate(s.getHourlyRate()).updatedAt(s.getUpdatedAt()).build();
    }

    private ParkingRecordResponse toRecordResponse(ParkingRecord r) {
        return ParkingRecordResponse.builder()
            .id(r.getId()).ticketNumber(r.getTicketNumber())
            .slotNumber(r.getParkingSlot().getSlotNumber())
            .licensePlate(r.getVehicle().getLicensePlate())
            .ownerName(r.getVehicle().getOwnerName())
            .entryTime(r.getEntryTime()).exitTime(r.getExitTime())
            .durationMinutes(r.getDurationMinutes())
            .totalAmount(r.getTotalAmount())
            .paymentStatus(r.getPaymentStatus().name())
            .paymentMethod(r.getPaymentMethod() != null ? r.getPaymentMethod().name() : null)
            .build();
    }

    private ReservationResponse toReservationResponse(Reservation r) {
        return ReservationResponse.builder()
            .id(r.getId()).confirmationCode(r.getConfirmationCode())
            .slotNumber(r.getParkingSlot().getSlotNumber())
            .licensePlate(r.getVehicle().getLicensePlate())
            .reservedFrom(r.getReservedFrom()).reservedUntil(r.getReservedUntil())
            .status(r.getStatus().name()).build();
    }
}

package com.parking.repository;

import com.parking.model.ParkingRecord;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Repository
public interface ParkingRecordRepository extends JpaRepository<ParkingRecord, Long> {

    Optional<ParkingRecord> findByVehicleIdAndExitTimeIsNull(Long vehicleId);

    Optional<ParkingRecord> findByTicketNumber(String ticketNumber);

    List<ParkingRecord> findByVehicleId(Long vehicleId);

    List<ParkingRecord> findByExitTimeIsNull();

    List<ParkingRecord> findByEntryTimeBetween(LocalDateTime start, LocalDateTime end);

    @Query("SELECT SUM(r.totalAmount) FROM ParkingRecord r WHERE r.paymentStatus = 'PAID' AND r.exitTime BETWEEN :start AND :end")
    BigDecimal getTotalRevenue(@Param("start") LocalDateTime start, @Param("end") LocalDateTime end);

    @Query("SELECT COUNT(r) FROM ParkingRecord r WHERE r.entryTime BETWEEN :start AND :end")
    Long countByEntryTimeBetween(@Param("start") LocalDateTime start, @Param("end") LocalDateTime end);

    @Query("SELECT r FROM ParkingRecord r WHERE r.parkingSlot.id = :slotId AND r.exitTime IS NULL")
    Optional<ParkingRecord> findActiveRecordBySlotId(@Param("slotId") Long slotId);
}

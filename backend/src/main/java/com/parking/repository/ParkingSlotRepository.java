package com.parking.repository;

import com.parking.model.ParkingSlot;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.stereotype.Repository;
import java.util.List;
import java.util.Optional;

@Repository
public interface ParkingSlotRepository extends JpaRepository<ParkingSlot, Long> {

    Optional<ParkingSlot> findBySlotNumber(String slotNumber);

    List<ParkingSlot> findByStatus(ParkingSlot.SlotStatus status);

    List<ParkingSlot> findByZoneAndStatus(String zone, ParkingSlot.SlotStatus status);

    List<ParkingSlot> findByFloorAndStatus(String floor, ParkingSlot.SlotStatus status);

    List<ParkingSlot> findBySlotTypeAndStatus(ParkingSlot.SlotType slotType, ParkingSlot.SlotStatus status);

    @Query("SELECT COUNT(s) FROM ParkingSlot s WHERE s.status = :status")
    Long countByStatus(ParkingSlot.SlotStatus status);

    @Query("SELECT s.zone, COUNT(s), SUM(CASE WHEN s.status = 'AVAILABLE' THEN 1 ELSE 0 END) FROM ParkingSlot s GROUP BY s.zone")
    List<Object[]> getSlotSummaryByZone();

    @Query("SELECT s.floor, COUNT(s), SUM(CASE WHEN s.status = 'AVAILABLE' THEN 1 ELSE 0 END) FROM ParkingSlot s GROUP BY s.floor")
    List<Object[]> getSlotSummaryByFloor();
}

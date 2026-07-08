package com.parking.repository;

import com.parking.model.Reservation;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Repository
public interface ReservationRepository extends JpaRepository<Reservation, Long> {

    Optional<Reservation> findByConfirmationCode(String confirmationCode);

    List<Reservation> findByVehicleId(Long vehicleId);

    List<Reservation> findByStatus(Reservation.ReservationStatus status);

    @Query("SELECT r FROM Reservation r WHERE r.parkingSlot.id = :slotId AND r.status = 'ACTIVE' AND r.reservedFrom <= :time AND r.reservedUntil >= :time")
    Optional<Reservation> findActiveReservationForSlot(@Param("slotId") Long slotId, @Param("time") LocalDateTime time);

    @Query("SELECT r FROM Reservation r WHERE r.status = 'ACTIVE' AND r.reservedUntil < :now")
    List<Reservation> findExpiredReservations(@Param("now") LocalDateTime now);
}

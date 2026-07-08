package com.parking.model;

import jakarta.persistence.*;
import lombok.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "parking_slots")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ParkingSlot {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true)
    private String slotNumber;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private SlotType slotType; // REGULAR, HANDICAPPED, EV, VIP

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private SlotStatus status; // AVAILABLE, OCCUPIED, RESERVED, MAINTENANCE

    @Column(nullable = false)
    private String floor;

    @Column(nullable = false)
    private String zone; // A, B, C, D

    private Double hourlyRate;

    @Column(updatable = false)
    private LocalDateTime createdAt;

    private LocalDateTime updatedAt;

    @PrePersist
    protected void onCreate() {
        createdAt = LocalDateTime.now();
        updatedAt = LocalDateTime.now();
    }

    @PreUpdate
    protected void onUpdate() {
        updatedAt = LocalDateTime.now();
    }

    public enum SlotType {
        REGULAR, HANDICAPPED, EV, VIP
    }

    public enum SlotStatus {
        AVAILABLE, OCCUPIED, RESERVED, MAINTENANCE
    }
}

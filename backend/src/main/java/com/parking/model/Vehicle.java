package com.parking.model;

import com.parking.config.CryptoConverter;
import jakarta.persistence.*;
import lombok.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "vehicles")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Vehicle {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    // Not encrypted: licensePlate is a lookup key (findByLicensePlate).
    @Column(nullable = false, unique = true)
    private String licensePlate;

    @Enumerated(EnumType.STRING)
    private VehicleType vehicleType; // CAR, MOTORCYCLE, TRUCK, EV

    private String ownerName;

    // PII encrypted at rest with AES-256-GCM (A4). Column holds ciphertext.
    @Convert(converter = CryptoConverter.class)
    @Column(length = 512)
    private String ownerPhone;

    @Convert(converter = CryptoConverter.class)
    @Column(length = 512)
    private String ownerEmail;
    private String vehicleColor;
    private String vehicleModel;

    @Column(updatable = false)
    private LocalDateTime createdAt;

    @PrePersist
    protected void onCreate() {
        createdAt = LocalDateTime.now();
    }

    public enum VehicleType {
        CAR, MOTORCYCLE, TRUCK, EV
    }
}

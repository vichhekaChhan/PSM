package com.parking.config;

import com.parking.model.ParkingSlot;
import com.parking.model.Role;
import com.parking.model.User;
import com.parking.repository.ParkingSlotRepository;
import com.parking.repository.UserRepository;
import org.springframework.security.crypto.password.PasswordEncoder;
import lombok.RequiredArgsConstructor;
import org.springframework.boot.CommandLineRunner;
import org.springframework.stereotype.Component;
import java.util.ArrayList;
import java.util.List;

@Component
@RequiredArgsConstructor
public class DataInitializer implements CommandLineRunner {

    private final ParkingSlotRepository slotRepository;
    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;

    @Override
    public void run(String... args) {
        if (slotRepository.count() > 0)
            return;

        List<ParkingSlot> slots = new ArrayList<>();
        String[] zones = { "A", "B", "C", "D" };
        String[] floors = { "G", "1", "2" };

        int count = 1;
        for (String floor : floors) {
            for (String zone : zones) {
                for (int i = 1; i <= 5; i++) {
                    ParkingSlot.SlotType type = ParkingSlot.SlotType.REGULAR;
                    double rate = 2.0;

                    if (count % 10 == 0) {
                        type = ParkingSlot.SlotType.HANDICAPPED;
                        rate = 1.0;
                    } else if (count % 7 == 0) {
                        type = ParkingSlot.SlotType.EV;
                        rate = 3.0;
                    } else if (count % 15 == 0) {
                        type = ParkingSlot.SlotType.VIP;
                        rate = 5.0;
                    }

                    slots.add(ParkingSlot.builder()
                            .slotNumber(floor + zone + String.format("%02d", i))
                            .slotType(type)
                            .status(ParkingSlot.SlotStatus.AVAILABLE)
                            .floor(floor)
                            .zone(zone)
                            .hourlyRate(rate)
                            .build());
                    count++;
                }
            }
        }
        slotRepository.saveAll(slots);
        System.out.println("✅ Initialized " + slots.size() + " parking slots");

        // Seed default users if none exist (H2 in-memory DB resets on restart)
        if (userRepository.count() == 0) {
            User admin = User.builder()
                    .fullName("Admin User")
                    .email("admin@parking.com")
                    .password(passwordEncoder.encode("admin123"))
                    .role(Role.ROLE_ADMIN)
                    .enabled(true)
                    .build();

            User operator = User.builder()
                    .fullName("Operator User")
                    .email("operator@parking.com")
                    .password(passwordEncoder.encode("operator123"))
                    .role(Role.ROLE_OPERATOR)
                    .enabled(true)
                    .build();

            User user = User.builder()
                    .fullName("Normal User")
                    .email("user@parking.com")
                    .password(passwordEncoder.encode("user123"))
                    .role(Role.ROLE_USER)
                    .enabled(true)
                    .build();

            userRepository.save(admin);
            userRepository.save(operator);
            userRepository.save(user);
            System.out.println("✅ Seeded default users: admin/operator/user");
        }
    }
}

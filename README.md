# 🅿️ ParkSmart — Parking Management System

A full-stack parking management system with a **Flutter** mobile frontend and **Spring Boot** backend.

### Quick note
This repository includes Docker-based local setup files and a set of security validation checks for CI and local verification.

---

## 🐳 Quick Start (Docker — recommended)

Deploy the whole backend (MySQL + Spring Boot API + Caddy TLS) locally in three commands. Requires **Docker + Docker Compose** and **openssl** (available in Git Bash on Windows, or WSL/macOS/Linux).

```bash
git clone https://github.com/vichhekaChhan/PSM.git && cd PSM
bash scripts/gen-secrets.sh      # generates a git-ignored .env with random DB / JWT / PII secrets
docker compose up -d --build     # builds + starts mysql, backend, caddy
```

The API is live at **https://localhost** (self-signed cert from Caddy's local CA — accept the browser warning, or use `curl -k`).

- Seeded logins: `admin@parking.com` / `admin123` · `operator@parking.com` / `operator123` · `user@parking.com` / `user123`
- Health check: `curl -k https://localhost/api/v1/parking/slots` → `401` (auth required = API is up)
- Stop: `docker compose down` · Wipe data too: `docker compose down -v`

> Prefer running the backend straight from Maven instead? See **Backend Setup (Spring Boot)** below.

---

## 📁 Project Structure

```
parking-system/
├── backend/                    # Spring Boot REST API
│   ├── src/main/java/com/parking/
│   │   ├── ParkingApplication.java
│   │   ├── controller/         # REST endpoints
│   │   ├── service/            # Business logic
│   │   ├── repository/         # JPA repositories
│   │   ├── model/              # JPA entities
│   │   ├── dto/                # Request/Response DTOs
│   │   └── config/             # Data initializer
│   ├── src/main/resources/
│   │   └── application.properties
│   └── pom.xml
│
└── flutter/                    # Flutter mobile app
    ├── lib/
    │   ├── main.dart
    │   ├── models/             # Data models
    │   ├── services/           # API service
    │   ├── screens/            # UI screens
    │   ├── widgets/            # Reusable widgets
    │   └── utils/              # Theme & constants
    └── pubspec.yaml
```

---

## 🚀 Backend Setup (Spring Boot)

### Prerequisites
- Java 17+
- Maven 3.8+
- MySQL 8+ running locally (or reachable over the network)

### Configuration
The backend now reads its database credentials and JWT secret from **environment
variables** — nothing sensitive is hardcoded in `application.properties` anymore.

1. Copy the example env file and fill in real values:
   ```bash
   cd backend
   cp .env.example .env
   ```
2. Export the variables in your shell (or use `direnv`/a dotenv loader):

   | Variable | Required | Default | Purpose |
   |---|---|---|---|
   | `DB_URL` | no | `jdbc:mysql://localhost:3306/parking_db?useSSL=false&serverTimezone=UTC&createDatabaseIfNotExist=true` | JDBC connection string |
   | `DB_USERNAME` | no | `root` | MySQL username |
   | `DB_PASSWORD` | no | *(empty)* | MySQL password |
   | `JWT_SECRET` | **yes** | *(none — app fails to start without it)* | HMAC key used to sign JWTs |
   | `JWT_EXPIRATION` | no | `86400000` (24h) | Token lifetime in ms |
   | `DDL_AUTO` | no | `update` | Hibernate schema strategy (`validate`/`none` recommended in real production) |

   Example (Linux/macOS):
   ```bash
   export DB_URL="jdbc:mysql://localhost:3306/parking_db?useSSL=false&serverTimezone=UTC&createDatabaseIfNotExist=true"
   export DB_USERNAME=parking_app
   export DB_PASSWORD='your-password'
   export JWT_SECRET=$(openssl rand -hex 32)
   ```

3. Create the MySQL database/user once (adjust names/password as you like):
   ```sql
   CREATE DATABASE IF NOT EXISTS parking_db;
   CREATE USER IF NOT EXISTS 'parking_app'@'localhost' IDENTIFIED BY 'your-password';
   GRANT ALL PRIVILEGES ON parking_db.* TO 'parking_app'@'localhost';
   FLUSH PRIVILEGES;
   ```

### Run
```bash
cd backend
mvn spring-boot:run
```

The server starts at **http://localhost:8080**. On first run, Hibernate creates the
schema in MySQL (`DDL_AUTO=update`) and `DataInitializer` seeds the default slots and
users, the same way it did with H2.

> H2 has been removed from the runtime classpath (it's now test-scope only). The
> in-memory dev database and `/h2-console` are no longer available — everything now
> talks to MySQL, including local development.

### REST API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api/v1/parking/dashboard` | Dashboard statistics |
| GET | `/api/v1/parking/slots` | All parking slots |
| GET | `/api/v1/parking/slots/available` | Available slots only |
| POST | `/api/v1/parking/slots` | Create a new slot |
| PATCH | `/api/v1/parking/slots/{id}/status` | Update slot status |
| POST | `/api/v1/parking/check-in` | Vehicle check-in |
| POST | `/api/v1/parking/check-out` | Vehicle check-out |
| GET | `/api/v1/parking/records` | All parking records |
| GET | `/api/v1/parking/records/active` | Currently parked vehicles |
| GET | `/api/v1/parking/records/ticket/{id}` | Lookup by ticket number |
| POST | `/api/v1/parking/reservations` | Create reservation |
| DELETE | `/api/v1/parking/reservations/{code}` | Cancel reservation |

### Sample Check-In Request
```json
POST /api/v1/parking/check-in
{
  "licensePlate": "ABC-1234",
  "vehicleType": "CAR",
  "ownerName": "John Doe",
  "ownerPhone": "+1234567890"
}
```

### Sample Check-Out Request
```json
POST /api/v1/parking/check-out
{
  "ticketNumber": "TKT-1234567890",
  "paymentMethod": "CARD"
}
```

---

## 📱 Flutter Frontend Setup

### Prerequisites
- Flutter SDK 3.0+
- Android Studio / VS Code with Flutter plugin
- Android Emulator or iOS Simulator

### Install & Run
```bash
cd flutter
flutter pub get
flutter run
```

### Configure API URL
Edit `lib/utils/app_theme.dart`:
```dart
class AppConstants {
  // For Android Emulator (localhost maps to 10.0.2.2)
  static const String baseUrl = 'http://10.0.2.2:8080/api/v1/parking';

  // For iOS Simulator
  // static const String baseUrl = 'http://localhost:8080/api/v1/parking';

  // For physical device (use your machine's local IP)
  // static const String baseUrl = 'http://192.168.1.X:8080/api/v1/parking';
}
```

### App Screens
| Screen | Description |
|--------|-------------|
| 📊 Dashboard | Live stats: occupancy rate, revenue, slot counts |
| 🗺️ Slots | Visual grid of all slots with zone/status filters |
| 🚗 Check In | Vehicle entry with auto or manual slot assignment |
| 🚪 Check Out | Ticket lookup, fare calculation, payment processing |
| 📋 Records | Active + historical parking records with search |

---

## 🏗️ Architecture

```
Flutter App
    │
    │  HTTP/REST (JSON)
    ▼
Spring Boot API
    │
    │  JPA/Hibernate
    ▼
MySQL
```

### Data Models
- **ParkingSlot** — Slot number, type (Regular/EV/VIP/Handicapped), status, zone, floor, rate
- **Vehicle** — License plate, owner info, vehicle type
- **ParkingRecord** — Entry/exit time, duration, payment, ticket number
- **Reservation** — Future slot reservations with confirmation codes

### Key Features
- ✅ Auto slot assignment on check-in
- ✅ Automatic fare calculation (hourly rate × hours)
- ✅ Scheduled job to expire old reservations
- ✅ MySQL-backed DB pre-seeded with 60 slots (3 floors × 4 zones × 5 slots)
- ✅ CORS enabled for cross-origin Flutter requests
- ✅ Dark-themed Flutter UI with animated occupancy ring

---

## 🔧 Customization

### Add More Slot Types
In `ParkingSlot.java`, add to `SlotType` enum, then update frontend `_typeIcon()` in `slots_screen.dart`.

### Change Hourly Rate
Update `DataInitializer.java` or use the API to set `hourlyRate` per slot.

### Add Authentication
Add Spring Security + JWT dependency to `pom.xml` and create an `AuthController`.

---

## 📦 Tech Stack

| Layer | Technology |
|-------|-----------|
| Frontend | Flutter 3, Dart, Provider 
| Backend | Spring Boot 3.2, Java 17 |
| ORM | Spring Data JPA, Hibernate |
| Database | MySQL SpringBoot backend
| HTTP | Spring MVC REST |
| Build | Maven (backend), pub (Flutter) |

class DashboardStats {
  final int totalSlots;
  final int availableSlots;
  final int occupiedSlots;
  final int reservedSlots;
  final int maintenanceSlots;
  final double todayRevenue;
  final int todayEntries;
  final int currentlyParked;
  final double occupancyRate;

  DashboardStats({
    required this.totalSlots,
    required this.availableSlots,
    required this.occupiedSlots,
    required this.reservedSlots,
    required this.maintenanceSlots,
    required this.todayRevenue,
    required this.todayEntries,
    required this.currentlyParked,
    required this.occupancyRate,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) => DashboardStats(
        totalSlots: json['totalSlots'] ?? 0,
        availableSlots: json['availableSlots'] ?? 0,
        occupiedSlots: json['occupiedSlots'] ?? 0,
        reservedSlots: json['reservedSlots'] ?? 0,
        maintenanceSlots: json['maintenanceSlots'] ?? 0,
        todayRevenue: (json['todayRevenue'] ?? 0).toDouble(),
        todayEntries: json['todayEntries'] ?? 0,
        currentlyParked: json['currentlyParked'] ?? 0,
        occupancyRate: (json['occupancyRate'] ?? 0).toDouble(),
      );

  factory DashboardStats.empty() => DashboardStats(
        totalSlots: 0,
        availableSlots: 0,
        occupiedSlots: 0,
        reservedSlots: 0,
        maintenanceSlots: 0,
        todayRevenue: 0,
        todayEntries: 0,
        currentlyParked: 0,
        occupancyRate: 0,
      );
}

class ParkingSlot {
  final int id;
  final String slotNumber;
  final String slotType;
  final String status;
  final String floor;
  final String zone;
  final double hourlyRate;

  ParkingSlot({
    required this.id,
    required this.slotNumber,
    required this.slotType,
    required this.status,
    required this.floor,
    required this.zone,
    required this.hourlyRate,
  });

  factory ParkingSlot.fromJson(Map<String, dynamic> json) => ParkingSlot(
        id: json['id'] ?? 0,
        slotNumber: json['slotNumber'] ?? '',
        slotType: json['slotType'] ?? 'REGULAR',
        status: json['status'] ?? 'AVAILABLE',
        floor: json['floor'] ?? '',
        zone: json['zone'] ?? '',
        hourlyRate: (json['hourlyRate'] ?? 2.0).toDouble(),
      );
}

class ParkingRecord {
  final int id;
  final String ticketNumber;
  final String slotNumber;
  final String licensePlate;
  final String? ownerName;
  final String entryTime;
  final String? exitTime;
  final int? durationMinutes;
  final double? totalAmount;
  final String paymentStatus;
  final String? paymentMethod;

  ParkingRecord({
    required this.id,
    required this.ticketNumber,
    required this.slotNumber,
    required this.licensePlate,
    this.ownerName,
    required this.entryTime,
    this.exitTime,
    this.durationMinutes,
    this.totalAmount,
    required this.paymentStatus,
    this.paymentMethod,
  });

  factory ParkingRecord.fromJson(Map<String, dynamic> json) => ParkingRecord(
        id: json['id'] ?? 0,
        ticketNumber: json['ticketNumber'] ?? '',
        slotNumber: json['slotNumber'] ?? '',
        licensePlate: json['licensePlate'] ?? '',
        ownerName: json['ownerName'],
        entryTime: json['entryTime'] ?? '',
        exitTime: json['exitTime'],
        durationMinutes: json['durationMinutes'],
        totalAmount: json['totalAmount'] != null
            ? (json['totalAmount']).toDouble()
            : null,
        paymentStatus: json['paymentStatus'] ?? 'PENDING',
        paymentMethod: json['paymentMethod'],
      );
}

class CheckInResponse {
  final String ticketNumber;
  final String slotNumber;
  final String licensePlate;
  final String entryTime;
  final double? hourlyRate;
  final String message;

  CheckInResponse({
    required this.ticketNumber,
    required this.slotNumber,
    required this.licensePlate,
    required this.entryTime,
    this.hourlyRate,
    required this.message,
  });

  factory CheckInResponse.fromJson(Map<String, dynamic> json) =>
      CheckInResponse(
        ticketNumber: json['ticketNumber'] ?? '',
        slotNumber: json['slotNumber'] ?? '',
        licensePlate: json['licensePlate'] ?? '',
        entryTime: json['entryTime'] ?? '',
        hourlyRate:
            json['hourlyRate'] != null ? (json['hourlyRate']).toDouble() : null,
        message: json['message'] ?? '',
      );
}

class CheckOutResponse {
  final String ticketNumber;
  final String slotNumber;
  final String licensePlate;
  final String entryTime;
  final String exitTime;
  final int durationMinutes;
  final double totalAmount;
  final String paymentStatus;
  final String message;

  CheckOutResponse({
    required this.ticketNumber,
    required this.slotNumber,
    required this.licensePlate,
    required this.entryTime,
    required this.exitTime,
    required this.durationMinutes,
    required this.totalAmount,
    required this.paymentStatus,
    required this.message,
  });

  factory CheckOutResponse.fromJson(Map<String, dynamic> json) =>
      CheckOutResponse(
        ticketNumber: json['ticketNumber'] ?? '',
        slotNumber: json['slotNumber'] ?? '',
        licensePlate: json['licensePlate'] ?? '',
        entryTime: json['entryTime'] ?? '',
        exitTime: json['exitTime'] ?? '',
        durationMinutes: json['durationMinutes'] ?? 0,
        totalAmount: (json['totalAmount'] ?? 0).toDouble(),
        paymentStatus: json['paymentStatus'] ?? '',
        message: json['message'] ?? '',
      );
}

class Reservation {
  final int id;
  final String confirmationCode;
  final String slotNumber;
  final String licensePlate;
  final String reservedFrom;
  final String reservedUntil;
  final String status;

  Reservation({
    required this.id,
    required this.confirmationCode,
    required this.slotNumber,
    required this.licensePlate,
    required this.reservedFrom,
    required this.reservedUntil,
    required this.status,
  });

  factory Reservation.fromJson(Map<String, dynamic> json) => Reservation(
        id: json['id'] ?? 0,
        confirmationCode: json['confirmationCode'] ?? '',
        slotNumber: json['slotNumber'] ?? '',
        licensePlate: json['licensePlate'] ?? '',
        reservedFrom: json['reservedFrom'] ?? '',
        reservedUntil: json['reservedUntil'] ?? '',
        status: json['status'] ?? '',
      );
}

class AuthResponse {
  final String token;
  final String role;
  final String fullName;
  final String email;

  AuthResponse({
    required this.token,
    required this.role,
    required this.fullName,
    required this.email,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) => AuthResponse(
        token: json['token'] ?? '',
        role: json['role'] ?? 'ROLE_USER',
        fullName: json['fullName'] ?? '',
        email: json['email'] ?? '',
      );
}

class UserProfile {
  final int id;
  final String fullName;
  final String email;
  final String role;
  final bool enabled;

  UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.enabled,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] ?? 0,
        fullName: json['fullName'] ?? '',
        email: json['email'] ?? '',
        role: json['role'] ?? 'ROLE_USER',
        enabled: json['enabled'] ?? true,
      );
}

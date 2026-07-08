import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/models.dart';
import '../utils/app_theme.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final String _base = AppConstants.baseUrl;
  String? _token;

  void setToken(String token) => _token = token;
  void clearToken() => _token = null;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Future<dynamic> _get(String endpoint) async {
    // NOTE: never log _headers/body — the Authorization header carries the JWT (A7).
    final res = await http.get(Uri.parse('$_base$endpoint'), headers: _headers);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      if (res.statusCode == 401) {
        throw Exception('Unauthorized (401): Please log in');
      }
      if (res.statusCode == 403) {
        throw Exception('Access denied (403): insufficient permissions');
      }
      final body = res.body?.trim();
      if (body == null || body.isEmpty) {
        throw Exception('Request failed (${res.statusCode})');
      }
      throw Exception('Request failed (${res.statusCode}): ${res.body}');
    }
    if (res.body.trim().isEmpty) {
      throw Exception('Empty response from server (GET ${_base}$endpoint)');
    }
    try {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic>) {
        if (body['success'] == false) {
          throw Exception(body['message'] ?? 'Request failed');
        }
        return body['data'];
      }
      // If response isn't a map, return the decoded value directly
      return body;
    } catch (e) {
      throw Exception(
          'Failed to parse JSON response: ${e.toString()}\nBody: ${res.body}');
    }
  }

  Future<Map<String, dynamic>> _post(
      String endpoint, Map<String, dynamic> data) async {
    // NOTE: never log _headers/body — they carry the JWT and user input (A7).
    final res = await http.post(
      Uri.parse('$_base$endpoint'),
      headers: _headers,
      body: jsonEncode(data),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      if (res.statusCode == 401) {
        throw Exception('Unauthorized (401): Please log in');
      }
      if (res.statusCode == 403) {
        throw Exception('Access denied (403): insufficient permissions');
      }
      final body = res.body?.trim();
      if (body == null || body.isEmpty) {
        throw Exception('Request failed (${res.statusCode})');
      }
      throw Exception('Request failed (${res.statusCode}): ${res.body}');
    }
    if (res.body.trim().isEmpty) {
      throw Exception('Empty response from server (POST ${_base}$endpoint)');
    }
    try {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (body['success'] == false) {
        throw Exception(body['message'] ?? 'Request failed');
      }
      return body['data'] ?? {};
    } catch (e) {
      throw Exception(
          'Failed to parse JSON response: ${e.toString()}\nBody: ${res.body}');
    }
  }

  Future<void> _delete(String endpoint) async {
    final res =
        await http.delete(Uri.parse('$_base$endpoint'), headers: _headers);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Request failed (${res.statusCode}): ${res.body}');
    }
    if (res.body.trim().isEmpty) {
      return;
    }
    try {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (body['success'] == false) {
        throw Exception(body['message'] ?? 'Request failed');
      }
    } catch (e) {
      throw Exception(
          'Failed to parse JSON response: ${e.toString()}\nBody: ${res.body}');
    }
  }

  Future<Map<String, dynamic>> _patch(
      String endpoint, Map<String, dynamic> data) async {
    // NOTE: never log _headers/body — they carry the JWT and user input (A7).
    final res = await http.patch(
      Uri.parse('$_base$endpoint'),
      headers: _headers,
      body: jsonEncode(data),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      if (res.statusCode == 401) {
        throw Exception('Unauthorized (401): Please log in');
      }
      if (res.statusCode == 403) {
        throw Exception('Access denied (403): insufficient permissions');
      }
      final body = res.body?.trim();
      if (body == null || body.isEmpty) {
        throw Exception('Request failed (${res.statusCode})');
      }
      throw Exception('Request failed (${res.statusCode}): ${res.body}');
    }
    if (res.body.trim().isEmpty) {
      return {};
    }
    try {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (body['success'] == false) {
        throw Exception(body['message'] ?? 'Request failed');
      }
      return body['data'] ?? {};
    } catch (e) {
      throw Exception(
          'Failed to parse JSON response: ${e.toString()}\nBody: ${res.body}');
    }
  }

  // ─── Dashboard ─────────────────────────────────────────────────────────────
  Future<DashboardStats> getDashboardStats() async {
    final data = await _get('/dashboard');
    return DashboardStats.fromJson(data);
  }

  // ─── Slots ─────────────────────────────────────────────────────────────────
  Future<List<ParkingSlot>> getAllSlots() async {
    final data = await _get('/slots');
    return (data as List).map((e) => ParkingSlot.fromJson(e)).toList();
  }

  Future<List<ParkingSlot>> getAvailableSlots() async {
    final data = await _get('/slots/available');
    return (data as List).map((e) => ParkingSlot.fromJson(e)).toList();
  }

  Future<ParkingSlot> createSlot({
    required String slotNumber,
    required String slotType,
    required String floor,
    required String zone,
    required double hourlyRate,
  }) async {
    final data = await _post('/slots', {
      'slotNumber': slotNumber,
      'slotType': slotType,
      'floor': floor,
      'zone': zone,
      'hourlyRate': hourlyRate,
    });
    return ParkingSlot.fromJson(data);
  }

  // ─── Check-In ──────────────────────────────────────────────────────────────
  Future<CheckInResponse> checkIn({
    required String licensePlate,
    String? slotNumber,
    String? vehicleType,
    String? ownerName,
    String? ownerPhone,
  }) async {
    final data = await _post('/check-in', {
      'licensePlate': licensePlate,
      if (slotNumber != null && slotNumber.isNotEmpty) 'slotNumber': slotNumber,
      if (vehicleType != null) 'vehicleType': vehicleType,
      if (ownerName != null && ownerName.isNotEmpty) 'ownerName': ownerName,
      if (ownerPhone != null && ownerPhone.isNotEmpty) 'ownerPhone': ownerPhone,
    });
    return CheckInResponse.fromJson(data);
  }

  // ─── Check-Out ─────────────────────────────────────────────────────────────
  Future<CheckOutResponse> checkOut({
    required String ticketNumber,
    String? paymentMethod,
  }) async {
    final data = await _post('/check-out', {
      'ticketNumber': ticketNumber,
      'paymentMethod': paymentMethod ?? 'CASH',
    });
    return CheckOutResponse.fromJson(data);
  }

  // ─── Records ───────────────────────────────────────────────────────────────
  Future<List<ParkingRecord>> getActiveRecords() async {
    final data = await _get('/records/active');
    return (data as List).map((e) => ParkingRecord.fromJson(e)).toList();
  }

  Future<List<ParkingRecord>> getAllRecords() async {
    final data = await _get('/records');
    return (data as List).map((e) => ParkingRecord.fromJson(e)).toList();
  }

  Future<ParkingRecord> getRecordByTicket(String ticket) async {
    final data = await _get('/records/ticket/$ticket');
    return ParkingRecord.fromJson(data);
  }

  // ─── Reservations ──────────────────────────────────────────────────────────
  Future<Reservation> createReservation({
    required String licensePlate,
    required String slotNumber,
    required DateTime reservedFrom,
    required DateTime reservedUntil,
    String? ownerName,
    String? ownerPhone,
  }) async {
    final data = await _post('/reservations', {
      'licensePlate': licensePlate,
      'slotNumber': slotNumber,
      'reservedFrom': reservedFrom.toIso8601String(),
      'reservedUntil': reservedUntil.toIso8601String(),
      if (ownerName != null) 'ownerName': ownerName,
      if (ownerPhone != null) 'ownerPhone': ownerPhone,
    });
    return Reservation.fromJson(data);
  }

  Future<void> cancelReservation(String code) async {
    await _delete('/reservations/$code');
  }

  // ─── Authentication ────────────────────────────────────────────────────────
  Future<AuthResponse> login(
      {required String email, required String password}) async {
    final data = await _post('/auth/login', {
      'email': email,
      'password': password,
    });
    return AuthResponse.fromJson(data);
  }

  Future<AuthResponse> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final data = await _post('/auth/register', {
      'fullName': fullName,
      'email': email,
      'password': password,
    });
    return AuthResponse.fromJson(data);
  }

  // Revoke the current token server-side (A2). Safe to ignore failures.
  Future<void> logout() async {
    await _post('/auth/logout', {});
  }

  // ─── User Management ───────────────────────────────────────────────────────
  Future<List<UserProfile>> getAllUsers() async {
    final data = await _get('/users');
    return (data as List).map((e) => UserProfile.fromJson(e)).toList();
  }

  Future<UserProfile> createUser({
    required String fullName,
    required String email,
    required String password,
    required String role,
  }) async {
    final data = await _post('/users', {
      'fullName': fullName,
      'email': email,
      'password': password,
      'role': role,
    });
    return UserProfile.fromJson(data);
  }

  Future<void> toggleUser(int userId) async {
    await _patch('/users/$userId/toggle', {});
  }

  Future<void> changeUserRole(int userId, String role) async {
    await _patch('/users/$userId/role', {'role': role});
  }

  Future<void> deleteUser(int userId) async {
    await _delete('/users/$userId');
  }
}

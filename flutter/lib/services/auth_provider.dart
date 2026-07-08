import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api_service.dart';

/// Session state. The JWT and session details are held in the OS-backed secure
/// store (Android Keystore / iOS Keychain), never in plaintext SharedPreferences
/// (A4/A7). The token is also never logged (see ApiService).
class AuthProvider extends ChangeNotifier {
  // Encrypted-at-rest storage; on Android use EncryptedSharedPreferences.
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  String? _token;
  String? _role;
  String? _fullName;
  String? _email;
  bool _loading = false;

  String? get token    => _token;
  String? get role     => _role;
  String? get fullName => _fullName;
  String? get email    => _email;
  bool   get loading   => _loading;
  bool   get isLoggedIn => _token != null;

  bool get isAdmin    => _role == 'ROLE_ADMIN';
  bool get isOperator => _role == 'ROLE_OPERATOR' || _role == 'ROLE_ADMIN';
  bool get isUser     => _role == 'ROLE_USER';

  // Load saved session on app start
  Future<void> loadFromStorage() async {
    _token    = await _storage.read(key: 'token');
    _role     = await _storage.read(key: 'role');
    _fullName = await _storage.read(key: 'fullName');
    _email    = await _storage.read(key: 'email');
    if (_token != null) ApiService().setToken(_token!);
    notifyListeners();
  }

  Future<String?> login(String email, String password) async {
    _loading = true;
    notifyListeners();
    try {
      final res = await ApiService().login(email: email, password: password);
      await _saveSession(res);
      return null; // null = success
    } catch (e) {
      _loading = false;
      notifyListeners();
      return e.toString().replaceAll('Exception: ', '');
    }
  }

  Future<String?> register(String fullName, String email, String password) async {
    _loading = true;
    notifyListeners();
    try {
      final res = await ApiService().register(
          fullName: fullName, email: email, password: password);
      await _saveSession(res);
      return null;
    } catch (e) {
      _loading = false;
      notifyListeners();
      return e.toString().replaceAll('Exception: ', '');
    }
  }

  Future<void> logout() async {
    // Revoke the token server-side (A2) before dropping local state.
    try {
      await ApiService().logout();
    } catch (_) {
      // Best-effort: still clear locally even if the network call fails.
    }
    await _storage.deleteAll();
    _token = null;
    _role  = null;
    _fullName = null;
    _email = null;
    ApiService().clearToken();
    notifyListeners();
  }

  Future<void> _saveSession(AuthResponse res) async {
    await _storage.write(key: 'token',    value: res.token);
    await _storage.write(key: 'role',     value: res.role);
    await _storage.write(key: 'fullName', value: res.fullName);
    await _storage.write(key: 'email',    value: res.email);

    _token    = res.token;
    _role     = res.role;
    _fullName = res.fullName;
    _email    = res.email;
    _loading  = false;

    ApiService().setToken(res.token);
    notifyListeners();
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final _storage = const FlutterSecureStorage();
  final _api = ApiService();

  Map<String, dynamic>? _user;
  bool _isLoggedIn = false;
  bool _loading = false;
  bool _isChecking = true; // ← ADDED: true until _checkLogin finishes
  String? _error;

  Map<String, dynamic>? get user => _user;
  bool get isLoggedIn => _isLoggedIn;
  bool get loading => _loading;
  bool get isChecking => _isChecking; // ← ADDED
  String? get error => _error;
  String get role => _user?['role'] ?? '';
  String get name => _user?['name'] ?? '';

  AuthProvider() {
    _checkLogin();
  }

  Future<void> _checkLogin() async {
    try {
      final token = await _storage.read(key: 'access_token');
      final role = await _storage.read(key: 'role');
      final name = await _storage.read(key: 'name');
      final userId = await _storage.read(key: 'user_id');
      final email = await _storage.read(key: 'email');

      if (token != null && role != null) {
        _isLoggedIn = true;
        _user = {
          'name': name ?? 'User',
          'role': role,
          'id': userId ?? '',
          'email': email ?? '',
        };
      }
    } catch (e) {
      // If storage fails, just go to login
      _isLoggedIn = false;
    } finally {
      _isChecking = false; // ← ADDED: always stop checking
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _api.dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });
      final data = res.data;
      await _storage.write(key: 'access_token', value: data['access_token']);
      await _storage.write(key: 'role', value: data['user']['role']);
      await _storage.write(key: 'name', value: data['user']['name']);
      await _storage.write(key: 'user_id', value: data['user']['id']);
      await _storage.write(key: 'email', value: data['user']['email']);
      _user = {
        'name': data['user']['name'],
        'role': data['user']['role'],
        'id': data['user']['id'],
        'email': data['user']['email'],
      };
      _isLoggedIn = true;
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Invalid email or password';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _storage.deleteAll();
    _user = null;
    _isLoggedIn = false;
    notifyListeners();
  }
}

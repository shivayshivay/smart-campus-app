import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AttendanceProvider extends ChangeNotifier {
  final _api = ApiService();
  List<Map<String, dynamic>> _records = [];
  List<Map<String, dynamic>> _stats = [];
  Map<String, dynamic>? _activeQR;
  bool _loading = false;
  String? _message;

  List<Map<String, dynamic>> get records => _records;
  List<Map<String, dynamic>> get stats => _stats;
  Map<String, dynamic>? get activeQR => _activeQR;
  bool get loading => _loading;
  String? get message => _message;

  Future<void> fetchMyAttendance() async {
    _loading = true; notifyListeners();
    try {
      final res = await _api.dio.get('/attendance/my');
      _records = List<Map<String, dynamic>>.from(res.data);
      final statsRes = await _api.dio.get('/attendance/stats');
      _stats = List<Map<String, dynamic>>.from(statsRes.data);
    } catch (e) { debugPrint('Error: $e'); }
    _loading = false; notifyListeners();
  }

  Future<bool> markAttendance(String sessionId, String token, {double? lat, double? lng}) async {
    try {
      final res = await _api.dio.post('/attendance/mark', data: {
        'sessionId': sessionId, 'token': token,
        if (lat != null) 'latitude': lat,
        if (lng != null) 'longitude': lng,
      });
      _message = res.data['message'];
      notifyListeners();
      return true;
    } catch (e) {
      _message = 'Failed to mark attendance. Please try again.';
      notifyListeners();
      return false;
    }
  }

  Future<void> generateQR(String subject, String room) async {
    try {
      final res = await _api.dio.post('/attendance/generate-qr', data: {'subject': subject, 'room': room});
      _activeQR = res.data;
      notifyListeners();
    } catch (e) { debugPrint('Error: $e'); }
  }
}

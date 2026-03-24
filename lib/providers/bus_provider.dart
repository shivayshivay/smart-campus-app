import 'package:flutter/material.dart';
import 'dart:async';
import '../services/api_service.dart';

class BusProvider extends ChangeNotifier {
  final _api = ApiService();
  List<Map<String, dynamic>> _buses = [];
  bool _loading = false;
  Timer? _refreshTimer;

  List<Map<String, dynamic>> get buses => _buses;
  bool get loading => _loading;

  Future<void> fetch() async {
    _loading = true; notifyListeners();
    try {
      final res = await _api.dio.get('/bus');
      _buses = List<Map<String, dynamic>>.from(res.data);
    } catch (e) { debugPrint('Error: $e'); }
    _loading = false; notifyListeners();
  }

  void startLiveTracking() {
    fetch();
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) => fetch());
  }

  void stopLiveTracking() { _refreshTimer?.cancel(); }

  @override
  void dispose() { _refreshTimer?.cancel(); super.dispose(); }
}

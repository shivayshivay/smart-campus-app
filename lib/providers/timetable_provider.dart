import 'package:flutter/material.dart';
import '../services/api_service.dart';

class TimetableProvider extends ChangeNotifier {
  final _api = ApiService();
  List<Map<String, dynamic>> _entries = [];
  bool _loading = false;

  List<Map<String, dynamic>> get entries => _entries;
  bool get loading => _loading;

  List<Map<String, dynamic>> get todayEntries {
    final days = ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
    final today = days[DateTime.now().weekday - 1];
    return _entries.where((e) => e['dayOfWeek'] == today).toList();
  }

  Future<void> fetch(String department, String semester) async {
    _loading = true; notifyListeners();
    try {
      final res = await _api.dio.get('/timetable',
        queryParameters: {'department': department, 'semester': semester});
      _entries = List<Map<String, dynamic>>.from(res.data);
    } catch (e) { debugPrint('Timetable fetch error: $e'); }
    _loading = false; notifyListeners();
  }

  Future<void> create(Map<String, dynamic> data) async {
    try {
      await _api.dio.post('/timetable', data: data);
    } catch (e) { debugPrint('Timetable create error: $e'); }
  }

  Future<void> update(String id, Map<String, dynamic> data) async {
    try {
      await _api.dio.put('/timetable/$id', data: data);
    } catch (e) { debugPrint('Timetable update error: $e'); }
  }

  Future<void> deleteEntry(String id) async {
    try {
      await _api.dio.delete('/timetable/$id');
    } catch (e) { debugPrint('Timetable delete error: $e'); }
  }
}
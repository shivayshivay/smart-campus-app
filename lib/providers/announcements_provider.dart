import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../services/api_service.dart';

class AnnouncementsProvider extends ChangeNotifier {
  final _api = ApiService();
  List<Map<String, dynamic>> _announcements = [];
  bool _loading = false;
  late IO.Socket _socket;

  List<Map<String, dynamic>> get announcements => _announcements;
  bool get loading => _loading;

  AnnouncementsProvider() { _connectSocket(); }

  void _connectSocket() {
    _socket = IO.io(ApiService.baseUrl, IO.OptionBuilder()
        .setTransports(['websocket']).disableAutoConnect().build());
    _socket.connect();
    _socket.on('new_announcement', (data) {
      _announcements.insert(0, Map<String, dynamic>.from(data));
      notifyListeners();
    });
  }

  Future<void> fetchAnnouncements({String? type}) async {
    _loading = true; notifyListeners();
    try {
      final res = await _api.dio.get('/announcements', queryParameters: type != null ? {'type': type} : null);
      _announcements = List<Map<String, dynamic>>.from(res.data);
    } catch (e) { debugPrint('Error: $e'); }
    _loading = false; notifyListeners();
  }

  Future<void> post(String title, String body, String type) async {
    await _api.dio.post('/announcements', data: {'title': title, 'body': body, 'type': type});
  }

  @override
  void dispose() { _socket.dispose(); super.dispose(); }
}

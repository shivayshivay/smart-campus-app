import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  // ✅ YOUR REAL BACKEND URL (FIXED)
  static const String baseUrl =
      'https://smart-campus-backend-production-0c7f.up.railway.app';

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late Dio _dio;
  final _storage = const FlutterSecureStorage();

  ApiService._internal() {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: 'access_token');

        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }

        return handler.next(options);
      },
      onError: (DioException error, handler) {
        print('API Error: ${error.response?.statusCode} - ${error.message}');

        if (error.response?.statusCode == 401) {
          print('Unauthorized - Token may be invalid or expired');
        }

        return handler.next(error);
      },
    ));
  }

  Dio get dio => _dio;
}
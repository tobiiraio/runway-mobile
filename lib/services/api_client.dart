import 'package:dio/dio.dart';
import 'storage_service.dart';

class ApiClient {
  late Dio _dio;
  final StorageService _storage;
  bool _isRefreshing = false;

  ApiClient(this._storage) {
    _dio = Dio();
    _setupInterceptors();
  }

  Future<void> init() async {
    final baseUrl = await _storage.getBaseUrl();
    _dio.options.baseUrl = baseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 10);
    _dio.options.receiveTimeout = const Duration(seconds: 10);
  }

  void updateBaseUrl(String url) {
    _dio.options.baseUrl = url;
  }

  void _setupInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.getAccessToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401 && !_isRefreshing) {
            _isRefreshing = true;
            try {
              final refreshToken = await _storage.getRefreshToken();
              if (refreshToken == null) {
                await _storage.clearTokens();
                handler.next(error);
                return;
              }
              final response = await _dio.post(
                '/auth/refresh',
                data: {'refreshToken': refreshToken},
                options: Options(headers: {'Authorization': null}),
              );
              final newAccess = response.data['accessToken'] as String;
              final newRefresh = response.data['refreshToken'] as String;
              final userId = await _storage.getUserId() ?? '';
              await _storage.saveTokens(
                accessToken: newAccess,
                refreshToken: newRefresh,
                userId: userId,
              );
              // Retry original request with new token
              final opts = error.requestOptions;
              opts.headers['Authorization'] = 'Bearer $newAccess';
              final retryResponse = await _dio.fetch(opts);
              handler.resolve(retryResponse);
            } catch (_) {
              await _storage.clearTokens();
              handler.next(error);
            } finally {
              _isRefreshing = false;
            }
          } else {
            handler.next(error);
          }
        },
      ),
    );
  }

  Dio get dio => _dio;
}

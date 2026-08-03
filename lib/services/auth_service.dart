import 'api_client.dart';
import 'storage_service.dart';

class AuthService {
  final ApiClient _client;
  final StorageService _storage;

  AuthService(this._client, this._storage);

  Future<void> requestOtp(String email) async {
    await _client.dio.post('/auth/request-otp', data: {'email': email});
  }

  Future<void> verifyOtp(String email, String code) async {
    final response = await _client.dio.post(
      '/auth/verify-otp',
      data: {'email': email, 'code': code},
    );
    await _storage.saveTokens(
      accessToken: response.data['accessToken'] as String,
      refreshToken: response.data['refreshToken'] as String,
      userId: response.data['userId'] as String,
    );
  }

  Future<void> logout() async {
    final refreshToken = await _storage.getRefreshToken();
    if (refreshToken != null) {
      try {
        await _client.dio.post('/auth/logout', data: {'refreshToken': refreshToken});
      } catch (_) {}
    }
    await _storage.clearTokens();
  }

  Future<bool> isLoggedIn() async {
    final token = await _storage.getAccessToken();
    return token != null;
  }
}

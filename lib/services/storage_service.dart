import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const _storage = FlutterSecureStorage();
  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';
  static const _userIdKey = 'user_id';
  static const _baseUrlPref = 'api_base_url';
  static const _themePref = 'theme_mode';
  static const String defaultBaseUrl = 'https://runway-api-production-64f4.up.railway.app';

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required String userId,
  }) async {
    await Future.wait([
      _storage.write(key: _accessKey, value: accessToken),
      _storage.write(key: _refreshKey, value: refreshToken),
      _storage.write(key: _userIdKey, value: userId),
    ]);
  }

  Future<String?> getAccessToken() => _storage.read(key: _accessKey);
  Future<String?> getRefreshToken() => _storage.read(key: _refreshKey);
  Future<String?> getUserId() => _storage.read(key: _userIdKey);

  Future<void> clearTokens() async {
    await Future.wait([
      _storage.delete(key: _accessKey),
      _storage.delete(key: _refreshKey),
      _storage.delete(key: _userIdKey),
    ]);
  }

  Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_baseUrlPref) ?? defaultBaseUrl;
  }

  Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlPref, url);
  }

  Future<String?> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themePref);
  }

  Future<void> setThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themePref, mode);
  }

  // Reminder times stored locally: "HH:mm" per trackId or null to clear.
  Future<String?> getReminderTime(String trackId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('reminder_$trackId');
  }

  Future<void> setReminderTime(String trackId, String? hhmm) async {
    final prefs = await SharedPreferences.getInstance();
    if (hhmm == null) {
      await prefs.remove('reminder_$trackId');
    } else {
      await prefs.setString('reminder_$trackId', hhmm);
    }
  }

  Future<Map<String, String>> getAllReminderTimes() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith('reminder_'));
    return {for (final k in keys) k.substring('reminder_'.length): prefs.getString(k)!};
  }
}

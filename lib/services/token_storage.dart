import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const _storage = FlutterSecureStorage();

  static Future<void> save(String token, String role) async {
    await _storage.write(key: 'token', value: token);
    await _storage.write(key: 'role', value: role);
  }

  static Future<String?> get token => _storage.read(key: 'token');
  static Future<String?> get role => _storage.read(key: 'role');

  // Only the login is removed, so that violation report codes are kept
  static Future<void> clear() async {
    await _storage.delete(key: 'token');
    await _storage.delete(key: 'role');
  }
}

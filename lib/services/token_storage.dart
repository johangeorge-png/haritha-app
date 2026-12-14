import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const _storage = FlutterSecureStorage();

  static Future<void> save(String token, String role) async {
    await _storage.write(key: 'token', value: token);
    await _storage.write(key: 'role', value: role);
  }

  static Future<String?> get token => _storage.read(key: 'token');
  static Future<String?> get role => _storage.read(key: 'role');

  static Future<void> clear() => _storage.deleteAll();
}

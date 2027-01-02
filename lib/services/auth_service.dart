import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'token_storage.dart';

class AuthService {
  Future<String?> registerCitizen({
    required String username,
    required String password,
    required String fullName,
    String? houseNumber,
    required String address,
    required int wardNo,
    String? pin,
    required String phone,
    String? email,
  }) async {
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/citizen/register'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'username': username,
            'password': password,
            'full_name': fullName,
            'house_number': houseNumber,
            'address': address,
            'ward_no': wardNo,
            'pin': pin,
            'phone': phone,
            'email': email,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 201) return null; // success
    try {
      return jsonDecode(res.body)['error'] ?? 'Registration failed';
    } catch (_) {
      return 'Unexpected server response (${res.statusCode})';
    }
  }

  Future<String?> login({
    required String username,
    required String password,
    required String role,
  }) async {
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'username': username,
            'password': password,
            'role': role,
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      await TokenStorage.save(data['token'], data['role']);
      return null; // success
    }
    try {
      return jsonDecode(res.body)['error'] ?? 'Login failed';
    } catch (_) {
      return 'Unexpected server response (${res.statusCode})';
    }
  }

  // Returns the saved role if the session is still valid, otherwise null.
  Future<String?> restoreSession() async {
    final token = await TokenStorage.token;
    if (token == null) return null;
    try {
      final res = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/me'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 8));

      if (res.statusCode == 200) return jsonDecode(res.body)['role'];
      if (res.statusCode == 401 || res.statusCode == 403) {
        await TokenStorage.clear(); // expired or account disabled
        return null;
      }
      return null;
    } catch (_) {
      // Server unreachable: keep the user in, using the role saved at login
      return await TokenStorage.role;
    }
  }

  // Change the logged-in user's password. Returns null on success.
  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final token = await TokenStorage.token;
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/account/change-password'),
          headers: {
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'current_password': currentPassword,
            'new_password': newPassword,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) return null; // success
    try {
      return jsonDecode(res.body)['error'] ?? 'Could not change password';
    } catch (_) {
      return 'Unexpected server response (${res.statusCode})';
    }
  }

  // Ask for a password reset code. Returns null on success.
  Future<String?> requestResetCode(String username) =>
      _postPublic('/password/forgot', {'username': username});

  // Set a new password using the code. Returns null on success.
  Future<String?> resetPassword({
    required String username,
    required String code,
    required String newPassword,
  }) => _postPublic('/password/reset', {
    'username': username,
    'code': code,
    'new_password': newPassword,
  });

  // POST without a login. Returns null on success, otherwise the error text.
  Future<String?> _postPublic(String path, Map<String, String> body) async {
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) return null;
    try {
      return jsonDecode(res.body)['error'] ?? 'Request failed';
    } catch (_) {
      return 'Unexpected server response (${res.statusCode})';
    }
  }
}
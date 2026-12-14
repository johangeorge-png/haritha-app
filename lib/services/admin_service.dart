import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'token_storage.dart';

// Friendly name for the role stored in the database
String roleLabel(String role) {
  switch (role) {
    case 'Citizen':
      return 'Household User';
    case 'Institution':
      return 'Commercial User';
    case 'Collector':
      return 'HKS Collector';
    default:
      return role;
  }
}

class AdminService {
  Future<Map<String, String>> _headers() async {
    final token = await TokenStorage.token;
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  String _errorOf(http.Response res, String fallback) {
    try {
      return jsonDecode(res.body)['error'] ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  Future<Map<String, dynamic>> getStats() async {
    final res = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/admin/stats'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw Exception(_errorOf(res, 'Failed to load'));
    return Map<String, dynamic>.from(jsonDecode(res.body));
  }

  // The logged-in admin's own details (login_id, username, name)
  Future<Map<String, dynamic>> getProfile() async {
    final res = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/admin/profile'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw Exception(_errorOf(res, 'Failed to load'));
    return Map<String, dynamic>.from(jsonDecode(res.body));
  }

  Future<List<Map<String, dynamic>>> getPending() async {
    final res = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/admin/pending'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw Exception(_errorOf(res, 'Failed to load'));
    return List<Map<String, dynamic>>.from(jsonDecode(res.body));
  }

  // status: 'Active' (approve) or 'Rejected'. Returns null on success.
  Future<String?> setStatus(int loginId, String status) async {
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/admin/status'),
          headers: await _headers(),
          body: jsonEncode({'login_id': loginId, 'status': status}),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) return null;
    return _errorOf(res, 'Update failed');
  }

  Future<List<Map<String, dynamic>>> getUsers({
    String? role,
    String? status,
    String? query,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/admin/users').replace(
      queryParameters: {
        if (role != null && role.isNotEmpty) 'role': role,
        if (status != null && status.isNotEmpty) 'status': status,
        if (query != null && query.isNotEmpty) 'q': query,
      },
    );
    final res = await http
        .get(uri, headers: await _headers())
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw Exception(_errorOf(res, 'Failed to load'));
    return List<Map<String, dynamic>>.from(jsonDecode(res.body));
  }

  // Admin creates a Local Body account. Returns null on success.
  Future<String?> createLocalBody({
    required String username,
    required String password,
    required String bodyName,
    required String bodyType,
    required String district,
    String? officeAddress,
    String? phone,
    String? email,
  }) async {
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/admin/local-body'),
          headers: await _headers(),
          body: jsonEncode({
            'username': username,
            'password': password,
            'body_name': bodyName,
            'body_type': bodyType,
            'district': district,
            'office_address': officeAddress,
            'phone': phone,
            'email': email,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 201) return null;
    return _errorOf(res, 'Could not create account');
  }

  // status: 'Blocked' or 'Active'. Returns null on success.
  Future<String?> setAccountStatus(int loginId, String status) async {
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/admin/account-status'),
          headers: await _headers(),
          body: jsonEncode({'login_id': loginId, 'status': status}),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) return null;
    return _errorOf(res, 'Update failed');
  }
}

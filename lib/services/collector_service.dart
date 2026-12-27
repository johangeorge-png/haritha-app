import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'token_storage.dart';

// Collector management, used by the Local Body only
class CollectorService {
  static const _timeout = Duration(seconds: 10);

  Uri _uri([String path = '']) =>
      Uri.parse('${ApiConfig.baseUrl}/localbody/collectors$path');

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

  // Collector: my name, ward and the households in that ward
  Future<Map<String, dynamic>> myHouseholds() async {
    final res = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/collector/households'),
          headers: await _headers(),
        )
        .timeout(_timeout);
    if (res.statusCode != 200) throw Exception(_errorOf(res, 'Failed to load'));
    return Map<String, dynamic>.from(jsonDecode(res.body));
  }

  Future<List<Map<String, dynamic>>> myWaste() async {
    final res = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/collector/waste'),
          headers: await _headers(),
        )
        .timeout(_timeout);
    if (res.statusCode != 200) throw Exception(_errorOf(res, 'Failed to load'));
    return List<Map<String, dynamic>>.from(jsonDecode(res.body));
  }

  Future<String?> saveStatus(int householdId, String status) async {
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/collector/status'),
          headers: await _headers(),
          body: jsonEncode({'household_id': householdId, 'status': status}),
        )
        .timeout(_timeout);
    if (res.statusCode == 200) return null;
    return _errorOf(res, 'Could not save the status');
  }

  Future<String?> saveWaste(
    int householdId,
    double wet,
    double dry,
    double ewaste,
  ) async {
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/collector/waste'),
          headers: await _headers(),
          body: jsonEncode({
            'household_id': householdId,
            'wet': wet,
            'dry': dry,
            'ewaste': ewaste,
          }),
        )
        .timeout(_timeout);
    if (res.statusCode == 201) return null;
    return _errorOf(res, 'Could not record the waste');
  }

  // Local Body: ward of each collector, keyed by login_id
  Future<Map<int, String>> getWards() async {
    final res = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/localbody/wards'),
          headers: await _headers(),
        )
        .timeout(_timeout);
    if (res.statusCode != 200) throw Exception(_errorOf(res, 'Failed to load'));
    return {
      for (final r in jsonDecode(res.body) as List)
        r['login_id'] as int: r['ward_no'].toString(),
    };
  }

  Future<String?> setWard(int loginId, String ward) async {
    final res = await http
        .put(
          Uri.parse('${ApiConfig.baseUrl}/localbody/wards/$loginId'),
          headers: await _headers(),
          body: jsonEncode({'ward_no': ward}),
        )
        .timeout(_timeout);
    if (res.statusCode == 200) return null;
    return _errorOf(res, 'Could not assign the ward');
  }

  Future<List<Map<String, dynamic>>> getCollectors() async {
    final res = await http
        .get(_uri(), headers: await _headers())
        .timeout(_timeout);
    if (res.statusCode != 200) throw Exception(_errorOf(res, 'Failed to load'));
    return List<Map<String, dynamic>>.from(jsonDecode(res.body));
  }

  // All of the methods below return null on success, or an error message.

  Future<String?> addCollector({
    required String username,
    required String password,
    required String name,
    required String phone,
  }) async {
    final res = await http
        .post(
          _uri(),
          headers: await _headers(),
          body: jsonEncode({
            'username': username,
            'password': password,
            'worker_name': name,
            'phone': phone,
          }),
        )
        .timeout(_timeout);
    if (res.statusCode == 201) return null;
    return _errorOf(res, 'Could not create account');
  }

  Future<String?> updateCollector(int loginId, String name, String phone) async {
    final res = await http
        .put(
          _uri('/$loginId'),
          headers: await _headers(),
          body: jsonEncode({'worker_name': name, 'phone': phone}),
        )
        .timeout(_timeout);
    if (res.statusCode == 200) return null;
    return _errorOf(res, 'Update failed');
  }

  // status: 'Blocked' or 'Active'
  Future<String?> setStatus(int loginId, String status) async {
    final res = await http
        .post(
          _uri('/$loginId/status'),
          headers: await _headers(),
          body: jsonEncode({'status': status}),
        )
        .timeout(_timeout);
    if (res.statusCode == 200) return null;
    return _errorOf(res, 'Update failed');
  }

  Future<String?> resetPassword(int loginId, String password) async {
    final res = await http
        .post(
          _uri('/$loginId/password'),
          headers: await _headers(),
          body: jsonEncode({'new_password': password}),
        )
        .timeout(_timeout);
    if (res.statusCode == 200) return null;
    return _errorOf(res, 'Could not reset password');
  }
}

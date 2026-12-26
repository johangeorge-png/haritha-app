import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'token_storage.dart';

// Violation reports: sent without login, reviewed by the Local Body
class ViolationService {
  static const _timeout = Duration(seconds: 30);
  static const _storage = FlutterSecureStorage();
  static const _codesKey = 'violation_codes';
  static const _json = {'Content-Type': 'application/json'};

  Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  String _errorOf(http.Response res, String fallback) {
    try {
      return jsonDecode(res.body)['error'] ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  // Secret codes of the reports sent from this phone
  Future<List<String>> _codes() async {
    final saved = await _storage.read(key: _codesKey);
    return saved == null ? [] : List<String>.from(jsonDecode(saved));
  }

  // Returns the new report ID, or throws with a message
  Future<int> submit({
    required String name,
    required String phone,
    required String type,
    required String location,
    required String description,
    Uint8List? photo,
  }) async {
    final res = await http
        .post(
          _uri('/violations'),
          headers: _json,
          body: jsonEncode({
            'name': name,
            'phone': phone,
            'type': type,
            'location': location,
            'description': description,
            if (photo != null) 'photo': base64Encode(photo),
          }),
        )
        .timeout(_timeout);
    if (res.statusCode != 201) {
      throw Exception(_errorOf(res, 'Could not send the report'));
    }
    final data = jsonDecode(res.body);
    // The report is saved; a storage problem must not invite a second submit
    try {
      final codes = [data['code'].toString(), ...await _codes()];
      await _storage.write(
        key: _codesKey,
        value: jsonEncode(codes.take(50).toList()),
      );
    } catch (_) {}
    return data['id'] as int;
  }

  Future<List<Map<String, dynamic>>> myReports() async {
    final codes = await _codes();
    if (codes.isEmpty) return [];
    final res = await http
        .post(
          _uri('/violations/status'),
          headers: _json,
          body: jsonEncode({'codes': codes}),
        )
        .timeout(_timeout);
    if (res.statusCode != 200) throw Exception(_errorOf(res, 'Failed to load'));
    return List<Map<String, dynamic>>.from(jsonDecode(res.body));
  }

  // ---------- Local Body ----------

  Future<Map<String, String>> authHeaders() async {
    final token = await TokenStorage.token;
    return {..._json, if (token != null) 'Authorization': 'Bearer $token'};
  }

  String photoUrl(int id) =>
      '${ApiConfig.baseUrl}/localbody/violations/$id/photo';

  Future<List<Map<String, dynamic>>> allReports() async {
    final res = await http
        .get(_uri('/localbody/violations'), headers: await authHeaders())
        .timeout(_timeout);
    if (res.statusCode != 200) throw Exception(_errorOf(res, 'Failed to load'));
    return List<Map<String, dynamic>>.from(jsonDecode(res.body));
  }

  // Returns null on success, or an error message
  Future<String?> setStatus(int id, String status) async {
    final res = await http
        .post(
          _uri('/localbody/violations/$id/status'),
          headers: await authHeaders(),
          body: jsonEncode({'status': status}),
        )
        .timeout(_timeout);
    if (res.statusCode == 200) return null;
    return _errorOf(res, 'Update failed');
  }
}

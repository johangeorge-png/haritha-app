import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'token_storage.dart';

// Problems reported by collectors and handled by the Local Body
class IssueService {
  static const _timeout = Duration(seconds: 10);

  Future<Map<String, String>> _headers() async {
    final token = await TokenStorage.token;
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  String _errorOf(http.Response res, String fallback) {
    try {
      return jsonDecode(res.body)['error'] ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  Future<List<Map<String, dynamic>>> _list(String path) async {
    final res = await http
        .get(_uri(path), headers: await _headers())
        .timeout(_timeout);
    if (res.statusCode != 200) throw Exception(_errorOf(res, 'Failed to load'));
    return List<Map<String, dynamic>>.from(jsonDecode(res.body));
  }

  // Collector: my reported issues
  Future<List<Map<String, dynamic>>> myIssues() => _list('/collector/issues');

  // Local Body: issues from my collectors
  Future<List<Map<String, dynamic>>> localBodyIssues() =>
      _list('/localbody/issues');

  // Returns null on success, or an error message
  Future<String?> report(
    String subject,
    String household,
    String description,
  ) async {
    final res = await http
        .post(
          _uri('/collector/issues'),
          headers: await _headers(),
          body: jsonEncode({
            'subject': subject,
            'household': household,
            'description': description,
          }),
        )
        .timeout(_timeout);
    if (res.statusCode == 201) return null;
    return _errorOf(res, 'Could not report the issue');
  }

  // Returns null on success, or an error message
  Future<String?> setStatus(int id, String status) async {
    final res = await http
        .post(
          _uri('/localbody/issues/$id/status'),
          headers: await _headers(),
          body: jsonEncode({'status': status}),
        )
        .timeout(_timeout);
    if (res.statusCode == 200) return null;
    return _errorOf(res, 'Update failed');
  }
}

import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class ApiService {
  static String get baseUrl => AppConfig.apiBaseUrl;
  static const Duration _requestTimeout = Duration(seconds: 15);

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<Map<String, String>> _getHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> get(String endpoint) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl$endpoint'),
            headers: await _getHeaders(),
          )
          .timeout(_requestTimeout);
      return _handleResponse(response);
    } on TimeoutException {
      throw Exception('Unable to reach server. Check backend/network and try again.');
    } on http.ClientException {
      throw Exception('Network error to $baseUrl. Verify SERVER_ORIGIN and internet/LAN connectivity.');
    }
  }

  Future<dynamic> post(String endpoint, Map<String, dynamic> data) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl$endpoint'),
            headers: await _getHeaders(),
            body: jsonEncode(data),
          )
          .timeout(_requestTimeout);
      return _handleResponse(response);
    } on TimeoutException {
      throw Exception('Unable to reach server. Check backend/network and try again.');
    } on http.ClientException {
      throw Exception('Network error to $baseUrl. Verify SERVER_ORIGIN and internet/LAN connectivity.');
    }
  }

  Future<dynamic> put(String endpoint, [Map<String, dynamic>? data]) async {
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl$endpoint'),
            headers: await _getHeaders(),
            body: data == null ? null : jsonEncode(data),
          )
          .timeout(_requestTimeout);
      return _handleResponse(response);
    } on TimeoutException {
      throw Exception('Unable to reach server. Check backend/network and try again.');
    } on http.ClientException {
      throw Exception('Network error to $baseUrl. Verify SERVER_ORIGIN and internet/LAN connectivity.');
    }
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    } else {
      dynamic parsed;
      try {
        parsed = response.body.isEmpty ? null : jsonDecode(response.body);
      } catch (_) {
        parsed = null;
      }

      String? message;
      if (parsed is Map) {
        final data = Map<String, dynamic>.from(parsed);
        message = data['message']?.toString();
        message ??= data['error']?.toString();
        message ??= data['errors']?.toString();
      } else if (parsed != null) {
        message = parsed.toString();
      }

      final rawBody = response.body.trim();
      if (rawBody.isNotEmpty) {
        final lower = rawBody.toLowerCase();
        final looksHtml = lower.startsWith('<!doctype html') || lower.startsWith('<html');
        if (looksHtml) {
          message ??= 'Backend endpoint unavailable at $baseUrl. Restart backend and verify SERVER_ORIGIN.';
        } else {
          message ??= rawBody;
        }
      }

      message ??= 'Request failed (${response.statusCode})';
      throw Exception(message);
    }
  }
}

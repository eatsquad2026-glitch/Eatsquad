import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  static const String _baseUrlPrefKey = 'eatsquad_api_base_url';
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  String _baseUrl = _defaultBaseUrl();
  String? _token;

  static String _defaultBaseUrl() {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (!kIsWeb && Platform.isAndroid) {
      // 10.0.2.2 maps Android Emulator directly to host machine localhost:3000
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  String get baseUrl => _baseUrl;
  String? get token => _token;

  Future<void> init(SharedPreferences prefs, {String? savedToken}) async {
    if (_envBaseUrl.isEmpty) {
      final savedUrl = prefs.getString(_baseUrlPrefKey);
      if (savedUrl != null && savedUrl.trim().isNotEmpty) {
        _baseUrl = _normalizeUrl(savedUrl);
      }
    }
    _token = savedToken;
  }

  Future<void> setBaseUrl(SharedPreferences prefs, String url) async {
    final cleaned = _normalizeUrl(url);
    _baseUrl = cleaned;
    await prefs.setString(_baseUrlPrefKey, cleaned);
  }

  void setToken(String? token) {
    _token = token;
  }

  String _normalizeUrl(String raw) {
    var trimmed = raw.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Map<String, String> _headers() {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (_token != null && _token!.isNotEmpty)
        'Authorization': 'Bearer $_token',
    };
  }

  Future<Map<String, dynamic>> get(String path) async {
    final uri = Uri.parse('$_baseUrl$path');
    try {
      final res = await http
          .get(uri, headers: _headers())
          .timeout(const Duration(seconds: 20));
      return _decodeResponse(res);
    } on SocketException {
      throw ApiException(
        'Cannot reach server ($_baseUrl). Check your connection or Server URL.',
      );
    }
  }

  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final uri = Uri.parse('$_baseUrl$path');
    try {
      final res = await http
          .post(
            uri,
            headers: _headers(),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 20));
      return _decodeResponse(res);
    } on SocketException {
      throw ApiException(
        'Cannot reach server ($_baseUrl). Check your connection or Server URL.',
      );
    }
  }

  Future<Map<String, dynamic>> patch(
    String path,
    Map<String, dynamic> body,
  ) async {
    final uri = Uri.parse('$_baseUrl$path');
    try {
      final res = await http
          .patch(uri, headers: _headers(), body: jsonEncode(body))
          .timeout(const Duration(seconds: 20));
      return _decodeResponse(res);
    } on SocketException {
      throw ApiException(
        'Cannot reach server ($_baseUrl). Check your connection or Server URL.',
      );
    }
  }

  Future<Map<String, dynamic>> delete(String path) async {
    final uri = Uri.parse('$_baseUrl$path');
    try {
      final res = await http
          .delete(uri, headers: _headers())
          .timeout(const Duration(seconds: 20));
      return _decodeResponse(res);
    } on SocketException {
      throw ApiException(
        'Cannot reach server ($_baseUrl). Check your connection or Server URL.',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response res) {
    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(
        'Unexpected server response (HTTP ${res.statusCode})',
        statusCode: res.statusCode,
      );
    }

    final success = decoded['success'] == true;
    if (res.statusCode >= 400 || !success) {
      final errMsg = (decoded['error'] as String?) ?? 'Request failed';
      throw ApiException(errMsg, statusCode: res.statusCode);
    }

    final data = decoded['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return <String, dynamic>{};
  }
}

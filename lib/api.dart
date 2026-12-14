import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, [this.status = 0]);
  @override
  String toString() => message;
}

/// Talks to the Laravel API (/api/...) using the saved login token.
class Api {
  static const _tokenKey = 'auth_token';
  static String? _token;

  static Future<String?> token() async {
    if (_token != null) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    return _token;
  }

  static Future<void> _saveToken(String? value) async {
    _token = value;
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, value);
    }
  }

  static Future<Map<String, dynamic>> _request(String method, String path, [Map<String, dynamic>? body]) async {
    final t = await token();
    final uri = Uri.parse('$kBaseUrl/api$path');
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (t != null) 'Authorization': 'Bearer $t',
    };

    http.Response res;
    try {
      res = method == 'GET'
          ? await http.get(uri, headers: headers).timeout(const Duration(seconds: 25))
          : await http.post(uri, headers: headers, body: jsonEncode(body ?? {})).timeout(const Duration(seconds: 25));
    } catch (_) {
      throw ApiException('No internet connection. Please check and try again.');
    }

    Map<String, dynamic> data = {};
    try {
      data = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {}

    if (res.statusCode == 401) {
      await _saveToken(null);
      throw ApiException('Your session has expired. Please log in again.', 401);
    }
    if (res.statusCode >= 400) {
      throw ApiException((data['message'] ?? 'Something went wrong (${res.statusCode}).').toString(), res.statusCode);
    }
    return data;
  }

  static Future<Map<String, dynamic>> login(String email, String password) async {
    final data = await _request('POST', '/login', {'email': email, 'password': password, 'device': 'android-app'});
    await _saveToken(data['token'] as String?);
    return data['user'] as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> me() async => (await _request('GET', '/me'))['user'] as Map<String, dynamic>;

  static Future<Map<String, dynamic>> dashboard() => _request('GET', '/app/dashboard');

  /// One-time link that opens a website page already logged in
  static Future<String> webLink(String path) async => (await _request('POST', '/app/web-link', {'path': path}))['url'] as String;

  static Future<void> logout() async {
    try {
      await _request('POST', '/logout');
    } catch (_) {}
    await _saveToken(null);
  }
}

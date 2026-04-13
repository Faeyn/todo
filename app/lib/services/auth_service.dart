import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../config.dart';

class AuthService extends ChangeNotifier {
  static const _tokenKey = 'auth_token';
  static const _usernameKey = 'auth_username';

  final _storage = const FlutterSecureStorage();

  String? _token;
  String? _username;

  String? get token => _token;
  String? get username => _username;
  bool get isLoggedIn => _token != null;

  /// Called once at startup to restore a saved session.
  Future<void> init() async {
    _token = await _storage.read(key: _tokenKey);
    _username = await _storage.read(key: _usernameKey);
  }

  Future<void> register(String username, String password) async {
    await _post('/auth/register', username, password, expectedStatus: 201);
  }

  Future<void> login(String username, String password) async {
    await _post('/auth/login', username, password, expectedStatus: 200);
  }

  Future<void> logout() async {
    _token = null;
    _username = null;
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _usernameKey);
    notifyListeners();
  }

  Future<void> _post(
    String path,
    String username,
    String password, {
    required int expectedStatus,
  }) async {
    final res = await http.post(
      Uri.parse('$kBaseUrl$path'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );

    if (res.statusCode != expectedStatus) {
      throw Exception(res.body.trim());
    }

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    _token = body['token'] as String;
    _username = body['username'] as String;

    await _storage.write(key: _tokenKey, value: _token);
    await _storage.write(key: _usernameKey, value: _username);
    notifyListeners();
  }
}

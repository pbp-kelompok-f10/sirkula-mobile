import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient extends ChangeNotifier {
  ApiClient({http.Client? client, FlutterSecureStorage? storage})
    : _client = client ?? http.Client(),
      _storage = storage ?? const FlutterSecureStorage();

  final http.Client _client;
  final FlutterSecureStorage _storage;
  String? _token;

  /// Cookie session Django. Keranjang di backend disimpan di session, jadi
  /// cookie ini harus dikirim ulang agar isi keranjang tidak hilang di
  /// setiap request. Di web, cookie sudah diurus browser.
  String? _sessionId;
  static const _sessionKey = 'session_id';

  static const _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  String get baseUrl => _configuredBaseUrl.replaceFirst(RegExp(r'/+$'), '');

  bool get isAuthenticated => _token != null;

  Future<void> restoreSession() async {
    _token = await _storage.read(key: 'auth_token');
    _sessionId = await _storage.read(key: _sessionKey);
    notifyListeners();
  }

  Future<dynamic> get(String path) => _request('GET', path);

  Future<dynamic> post(String path, Map<String, dynamic> data) =>
      _request('POST', path, data);

  Future<dynamic> put(String path, Map<String, dynamic> data) =>
      _request('PUT', path, data);

  Future<dynamic> patch(String path, Map<String, dynamic> data) =>
      _request('PATCH', path, data);

  Future<dynamic> delete(String path) => _request('DELETE', path);

  Future<dynamic> uploadAvatar(Uint8List bytes, String filename) async {
    try {
      return await sendMultipart(
        'PATCH',
        'accounts/profile/',
        files: [
          http.MultipartFile.fromBytes('avatar', bytes, filename: filename),
        ],
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        'Tidak dapat mengunggah avatar. Periksa koneksi dan coba lagi.',
      );
    }
  }

  Future<dynamic> sendMultipart(
    String method,
    String path, {
    Map<String, String> fields = const {},
    List<http.MultipartFile> files = const [],
  }) async {
    final uri = Uri.parse('$baseUrl/api/v1/$path');
    final request = http.MultipartRequest(method, uri);

    request.headers['Accept'] = 'application/json';

    if (_token != null) {
      request.headers['Authorization'] = 'Token $_token';
    }

    request.fields.addAll(fields);
    request.files.addAll(files);

    late final http.Response response;

    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 30));

      response = await http.Response.fromStream(streamed);
    } catch (_) {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi dan alamat API.',
      );
    }

    return _decodeResponse(response);
  }

  Future<void> _rememberSession(http.Response response) async {
    final cookies = response.headers['set-cookie'];
    final match = cookies == null
        ? null
        : RegExp(r'sessionid=([^;]*)').firstMatch(cookies);
    if (match == null) return;
    final value = match.group(1)!;
    if (value == _sessionId) return;
    _sessionId = value.isEmpty ? null : value;
    await _saveSession();
  }

  Future<void> _saveSession() async {
    try {
      if (_sessionId == null) {
        await _storage.delete(key: _sessionKey);
      } else {
        await _storage.write(key: _sessionKey, value: _sessionId);
      }
    } catch (_) {
      // Penyimpanan gagal hanya membuat keranjang hilang saat app ditutup.
    }
  }

  Future<dynamic> _request(
    String method,
    String path, [
    Map<String, dynamic>? data,
  ]) async {
    final uri = Uri.parse('$baseUrl/api/v1/$path');

    final headers = <String, String>{
      'Accept': 'application/json',
      if (data != null) 'Content-Type': 'application/json',
      if (_token != null) 'Authorization': 'Token $_token',
      if (_sessionId != null && !kIsWeb) 'Cookie': 'sessionid=$_sessionId',
    };

    late final http.Response response;

    try {
      final Future<http.Response> pending;

      switch (method) {
        case 'GET':
          pending = _client.get(uri, headers: headers);
        case 'POST':
          pending = _client.post(uri, headers: headers, body: jsonEncode(data));
        case 'PUT':
          pending = _client.put(uri, headers: headers, body: jsonEncode(data));
        case 'PATCH':
          pending = _client.patch(
            uri,
            headers: headers,
            body: jsonEncode(data),
          );
        case 'DELETE':
          pending = _client.delete(uri, headers: headers);
        default:
          throw ApiException('Metode HTTP tidak didukung: $method');
      }

      response = await pending.timeout(const Duration(seconds: 20));
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi dan alamat API.',
      );
    }
    await _rememberSession(response);

    if (method == 'POST' &&
        path == 'accounts/login/' &&
        response.statusCode == 400) {
      throw const ApiException(
        'Email atau kata sandi tidak valid.',
        statusCode: 400,
      );
    }

    return _decodeResponse(response);
  }

  dynamic _decodeResponse(http.Response response) {
    dynamic body;

    if (response.body.isNotEmpty) {
      try {
        body = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        throw ApiException(
          'Respons server tidak valid.',
          statusCode: response.statusCode,
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = _extractErrorMessage(body, response.statusCode);
      throw ApiException(message, statusCode: response.statusCode);
    }

    return body;
  }

  String _extractErrorMessage(dynamic body, int statusCode) {
    if (statusCode == 401 || statusCode == 403) {
      return 'Kamu tidak memiliki akses. Silakan login kembali.';
    }

    if (body is Map) {
      if (body['detail'] != null) {
        return body['detail'].toString();
      }

      for (final entry in body.entries) {
        final value = entry.value;

        if (value is List && value.isNotEmpty) {
          return value.first.toString();
        }

        if (value is String && value.isNotEmpty) {
          return value;
        }
      }
    }

    return 'Permintaan gagal ($statusCode).';
  }

  Future<void> login(String email, String password) async {
    final result = await post('accounts/login/', {
      'email': email,
      'password': password,
    });

    final token = result is Map ? result['token'] : null;

    if (token is! String || token.isEmpty) {
      throw const ApiException('Respons login tidak memiliki token.');
    }

    await _storage.write(key: 'auth_token', value: token);
    _token = token;
    // Keranjang milik pengguna sebelumnya tidak boleh terbawa.
    _sessionId = null;
    await _saveSession();
    notifyListeners();
  }

  Future<void> logout() async {
    await post('accounts/logout/', {});
    await _storage.delete(key: 'auth_token');
    _token = null;
    _sessionId = null;
    await _saveSession();
    notifyListeners();
  }

  Future<dynamic> register({
    required String fullName,
    required String email,
    required String password,
    String location = '',
  }) {
    return post('accounts/register/', {
      'full_name': fullName,
      'email': email,
      'password': password,
      'location': location,
    });
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}

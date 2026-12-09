//import 'dart:typed_data';
import 'dart:convert';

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

  static const _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    //defaultValue: 'https://zayyan-ramadzaki-sirkula.pws.cs.ui.ac.id',
    defaultValue: 'http://127.0.0.1:8000',
  );

  String get baseUrl => _configuredBaseUrl.replaceFirst(RegExp(r'/+$'), '');

  bool get isAuthenticated => _token != null;

  Future<void> restoreSession() async {
    _token = await _storage.read(key: 'auth_token');
    notifyListeners();
  }

  Future<dynamic> get(String path) => _request('GET', path);

  Future<dynamic> post(String path, Map<String, dynamic> data) =>
      _request('POST', path, data);

  Future<dynamic> patch(String path, Map<String, dynamic> data) =>
      _request('PATCH', path, data);

  Future<dynamic> uploadAvatar(Uint8List bytes, String filename) async {
  final uri = Uri.parse('$baseUrl/api/v1/accounts/profile/');

  final request = http.MultipartRequest('PATCH', uri);

  request.headers.addAll({
    'Accept': 'application/json',
    if (_token != null) 'Authorization': 'Token $_token',
  });

  request.files.add(
    http.MultipartFile.fromBytes(
      'avatar',
      bytes,
      filename: filename,
    ),
  );

  try {
    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 30),
    );

    final response = await http.Response.fromStream(streamedResponse);

    dynamic body;
    if (response.body.isNotEmpty) {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Gagal mengunggah avatar (${response.statusCode}).';

      if (body is Map) {
        if (body['avatar'] != null) {
          message = body['avatar'].toString();
        } else if (body['detail'] != null) {
          message = body['detail'].toString();
        }
      }

      throw ApiException(message, statusCode: response.statusCode);
    }

    return body;
  } on ApiException {
    rethrow;
  } catch (_) {
    throw const ApiException(
      'Tidak dapat mengunggah avatar. Periksa koneksi dan coba lagi.',
    );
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
    };
    late final http.Response response;
    try {
      response = await (() {
        if (method == 'GET') {
          return _client.get(uri, headers: headers);
        } else if (method == 'PATCH') {
          return _client.patch(uri, headers: headers, body: jsonEncode(data));
        } else {
          return _client.post(uri, headers: headers, body: jsonEncode(data));
        }
      })().timeout(const Duration(seconds: 20));
    } catch (_) {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi dan alamat API.',
      );
    }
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
      String message;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        String message;

        if (body is Map) {
          message = body.values
            .expand((value) => value is List ? value : [value])
            .join('\n')
            .replaceAll('[', '')
            .replaceAll(']', '');
        } else if (body != null) {
          message = body.toString();
        } else {
          message = 'Permintaan gagal (${response.statusCode}).';
        }

        if (method == 'POST' &&
            path == 'accounts/login/' &&
            response.statusCode == 400) {
          message = 'Email atau kata sandi tidak valid.';
        }

        throw ApiException(message, statusCode: response.statusCode);
      } else if (method == 'POST' &&
          path == 'accounts/login/' &&
          response.statusCode == 400) {
        message = 'Email atau kata sandi tidak valid.';
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        message = 'Kamu tidak memiliki akses. Silakan login kembali.';
      } else {
        message = 'Permintaan gagal (${response.statusCode}).';
      }

      throw ApiException(message, statusCode: response.statusCode);
    }
    return body;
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
    notifyListeners();
  }

  Future<void> logout() async {
    await post('accounts/logout/', {});
    await _storage.delete(key: 'auth_token');
    _token = null;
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



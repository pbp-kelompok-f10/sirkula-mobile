import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ChangeNotifier;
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
  int _sessionRevision = 0;

  static const _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://zayyan-ramadzaki-sirkula.pws.cs.ui.ac.id',
  );

  String get baseUrl => _configuredBaseUrl.replaceFirst(RegExp(r'/+$'), '');

  bool get isAuthenticated => _token != null;

  int get sessionRevision => _sessionRevision;

  Future<void> restoreSession() async {
    final revision = _sessionRevision;
    final token = await _storage.read(key: 'auth_token');
    if (revision == _sessionRevision) _setToken(token);
  }

  void _setToken(String? token) {
    if (_token == token) return;
    _token = token;
    _sessionRevision++;
    notifyListeners();
  }

  Future<Uint8List> getWardrobePhoto(int photoId) async {
    final token = _token;
    final revision = _sessionRevision;
    if (token == null) {
      throw const ApiException('Masuk untuk melihat foto.', statusCode: 401);
    }

    // Use the configured backend and photo ID, never a URL from the payload.
    final abort = Completer<void>();
    final request =
        http.AbortableRequest(
            'GET',
            Uri.parse('$baseUrl/api/v1/wardrobe/photos/$photoId/'),
            abortTrigger: abort.future,
          )
          ..followRedirects = false
          ..headers['Authorization'] = 'Token $token'
          ..headers['Accept'] = 'image/jpeg, image/png, image/webp';

    try {
      final bytes = await _readWardrobePhoto(request).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          abort.complete();
          throw const ApiException('Waktu memuat foto habis.');
        },
      );
      if (revision != _sessionRevision) {
        throw const ApiException('Sesi telah berubah.', statusCode: 401);
      }
      return bytes;
    } on http.ClientException {
      throw const ApiException('Foto tidak dapat dimuat.');
    }
  }

  Future<Uint8List> _readWardrobePhoto(http.BaseRequest request) async {
    const maxBytes = 5 * 1024 * 1024;
    final response = await _client.send(request);
    final contentType = response.headers['content-type']?.split(';').first;
    if (response.statusCode != 200 ||
        !const {
          'image/jpeg',
          'image/png',
          'image/webp',
        }.contains(contentType) ||
        (response.contentLength ?? 0) > maxBytes) {
      await response.stream.listen(null).cancel();
      throw ApiException(
        'Foto tidak tersedia.',
        statusCode: response.statusCode,
      );
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response.stream) {
      if (bytes.length + chunk.length > maxBytes) {
        throw const ApiException('Ukuran foto melebihi batas.');
      }
      bytes.add(chunk);
    }
    return bytes.takeBytes();
  }

  Future<Map<String, dynamic>> createWardrobeItem({
    required String name,
    required int categoryId,
    required List<({String filename, Uint8List bytes})> photos,
  }) async {
    final token = _token;
    if (token == null) {
      throw const ApiException(
        'Masuk untuk menambahkan pakaian.',
        statusCode: 401,
      );
    }
    final itemName = name.trim();
    if (itemName.isEmpty || categoryId <= 0) {
      throw const ApiException('Isi nama pakaian dan pilih kategori.');
    }
    if (photos.isEmpty || photos.length > 5) {
      throw const ApiException('Pilih satu sampai lima foto.');
    }
    if (photos.any(
      (photo) => photo.bytes.isEmpty || photo.bytes.length > 5000000,
    )) {
      throw const ApiException('Setiap foto harus berukuran maksimal 5 MB.');
    }

    return _saveWardrobeItem(
      method: 'POST',
      path: 'wardrobe/items/',
      fields: {'name': itemName, 'category': '$categoryId', 'status': 'active'},
      photos: photos,
    );
  }

  Future<Map<String, dynamic>> updateWardrobeItem({
    required int itemId,
    required String name,
    required int categoryId,
    required List<({String filename, Uint8List bytes})> newPhotos,
    required List<int> deletePhotoIds,
  }) {
    final itemName = name.trim();
    if (itemName.isEmpty || itemName.length > 100 || categoryId <= 0) {
      throw const ApiException(
        'Isi nama maksimal 100 karakter dan pilih kategori.',
      );
    }
    if (newPhotos.length > 5 ||
        newPhotos.any(
          (photo) => photo.bytes.isEmpty || photo.bytes.length > 5000000,
        )) {
      throw const ApiException(
        'Pilih maksimal lima foto baru, masing-masing maksimal 5 MB.',
      );
    }
    return _saveWardrobeItem(
      method: 'PATCH',
      path: 'wardrobe/items/$itemId/',
      fields: {
        'name': itemName,
        'category': '$categoryId',
        for (final (index, id) in deletePhotoIds.indexed)
          'delete_photos[$index]': '$id',
      },
      photos: newPhotos,
    );
  }

  Future<void> deleteWardrobeItem(int itemId) async {
    final abort = Completer<void>();
    await _sendWardrobeMutation(
      http.AbortableRequest(
        'DELETE',
        Uri.parse('$baseUrl/api/v1/wardrobe/items/$itemId/'),
        abortTrigger: abort.future,
      ),
      abort,
    );
  }

  Future<Map<String, dynamic>> _saveWardrobeItem({
    required String method,
    required String path,
    required Map<String, String> fields,
    required List<({String filename, Uint8List bytes})> photos,
  }) async {
    final abort = Completer<void>();
    final request =
        http.AbortableMultipartRequest(
            method,
            Uri.parse('$baseUrl/api/v1/$path'),
            abortTrigger: abort.future,
          )
          ..fields.addAll(fields)
          ..files.addAll(
            photos.map(
              (photo) => http.MultipartFile.fromBytes(
                'photos',
                photo.bytes,
                filename: photo.filename,
              ),
            ),
          );
    final body = await _sendWardrobeMutation(request, abort);
    if (body is Map<String, dynamic>) return body;
    throw const ApiException('Respons pakaian tidak valid.');
  }

  Future<dynamic> _sendWardrobeMutation(
    http.BaseRequest request,
    Completer<void> abort,
  ) async {
    final token = _token;
    if (token == null) {
      throw const ApiException(
        'Masuk untuk mengelola pakaian.',
        statusCode: 401,
      );
    }
    final revision = _sessionRevision;
    request
      ..followRedirects = false
      ..headers['Accept'] = 'application/json'
      ..headers['Authorization'] = 'Token $token';
    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(
            const Duration(seconds: 60),
            onTimeout: () {
              abort.complete();
              throw const ApiException(
                'Waktu habis. Muat ulang lemari untuk memeriksa hasilnya.',
              );
            },
          );
    } on http.ClientException {
      throw const ApiException(
        'Koneksi terputus. Muat ulang lemari untuk memeriksa hasilnya.',
      );
    }
    if (revision != _sessionRevision) {
      throw const ApiException('Sesi telah berubah.', statusCode: 401);
    }
    return _decodeResponse(response);
  }

  Future<dynamic> get(String path) => _request('GET', path);

  Future<dynamic> post(String path, Map<String, dynamic> data) =>
      _request('POST', path, data);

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
      response =
          await (method == 'GET'
                  ? _client.get(uri, headers: headers)
                  : _client.post(uri, headers: headers, body: jsonEncode(data)))
              .timeout(const Duration(seconds: 20));
    } catch (_) {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi dan alamat API.',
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
      final message = body is Map && body['detail'] != null
          ? body['detail'].toString()
          : 'Permintaan gagal (${response.statusCode}).';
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
    _setToken(token);
  }

  Future<void> logout() async {
    await post('accounts/logout/', {});
    await _storage.delete(key: 'auth_token');
    _setToken(null);
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ChangeNotifier, kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;

  /// Kode error dari backend, misalnya `preview_disabled` atau `busy`.
  final String? code;

  @override
  String toString() => message;
}

class ApiClient extends ChangeNotifier {
  ApiClient({
    http.Client? client,
    FlutterSecureStorage? storage,
    String? baseUrl,
  }) : _client = client ?? http.Client(),
       _storage = storage ?? const FlutterSecureStorage(),
       // ignore: prefer_initializing_formals
       _baseUrl = baseUrl;

  /// Menimpa `API_BASE_URL`; dipakai terutama oleh tes agar tidak bergantung
  /// pada alamat default.
  final String? _baseUrl;

  final http.Client _client;
  final FlutterSecureStorage _storage;
  String? _token;
  int _sessionRevision = 0;

  /// Cookie session Django. Keranjang di backend disimpan di session, jadi
  /// cookie ini harus dikirim ulang agar isi keranjang tidak hilang di
  /// setiap request. Di web, cookie sudah diurus browser.
  String? _sessionId;
  static const _sessionKey = 'session_id';

  static const _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://zayyan-ramadzaki-sirkula.pws.cs.ui.ac.id',
  );

  String get baseUrl =>
      (_baseUrl ?? _configuredBaseUrl).replaceFirst(RegExp(r'/+$'), '');

  bool get isAuthenticated => _token != null;

  int get sessionRevision => _sessionRevision;

  Future<void> restoreSession() async {
    final revision = _sessionRevision;
    final token = await _storage.read(key: 'auth_token');
    final sessionId = await _storage.read(key: _sessionKey);
    if (revision != _sessionRevision) return;
    _sessionId = sessionId;
    _setToken(token);
  }

  void _setToken(String? token) {
    if (_token == token) return;
    _token = token;
    _sessionRevision++;
    _currentUsername = null;
    notifyListeners();
  }

  Future<String?>? _currentUsername;

  /// Username akun yang sedang login, diambil sekali per sesi dari profil.
  /// `null` bila belum login atau profil gagal dimuat.
  Future<String?> currentUsername() {
    if (!isAuthenticated) return Future.value(null);
    final revision = _sessionRevision;
    return _currentUsername ??= () async {
      try {
        final profile = await get('accounts/profile/');
        final username = profile is Map ? profile['username'] : null;
        return username is String && username.isNotEmpty ? username : null;
      } catch (_) {
        if (revision == _sessionRevision) _currentUsername = null;
        return null;
      }
    }();
  }

  Future<Uint8List> getWardrobePhoto(int photoId) => _getPrivateImage(
    Uri.parse('$baseUrl/api/v1/wardrobe/photos/$photoId/'),
    contentTypes: const {'image/jpeg', 'image/png', 'image/webp'},
    maxBytes: 5 * 1024 * 1024,
  );

  Future<String> getOutfitPreviewStatus(
    String conversationId,
    int version,
  ) async {
    final path = _outfitPreviewPath(conversationId, version);
    if (!isAuthenticated) {
      throw const ApiException('Masuk untuk melihat preview.', statusCode: 401);
    }
    final revision = _sessionRevision;
    final body = await get('$path?version=$version');
    if (revision != _sessionRevision) {
      throw const ApiException('Sesi telah berubah.', statusCode: 401);
    }
    if (body is Map && body['preview_status'] is String) {
      return body['preview_status'] as String;
    }
    throw const ApiException('Status preview tidak dapat dibaca.');
  }

  Future<Uint8List> getOutfitPreviewImage(
    String conversationId,
    int version,
  ) async {
    final path = _outfitPreviewPath(conversationId, version);
    return _getPrivateImage(
      Uri.parse('$baseUrl/api/v1/${path}image/')
          .replace(queryParameters: {'version': '$version'}),
      contentTypes: const {'image/png'},
      maxBytes: 20 * 1024 * 1024,
    );
  }

  String _outfitPreviewPath(String conversationId, int version) {
    final uuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    if (!uuid.hasMatch(conversationId) || version < 0) {
      throw const ApiException('Percakapan atau versi preview tidak valid.');
    }
    return 'outfits/conversations/$conversationId/preview/';
  }

  Future<dynamic> matchOutfit({
    required String prompt,
    required String requestKey,
    String? recommendation,
    String? conversationId,
    int? version,

    /// Mode "selected": cari pasangan untuk satu pakaian Wardrobe.
    int? itemId,
  }) {
    final String path;
    if (conversationId == null) {
      path = 'outfits/matches/';
    } else {
      _outfitPreviewPath(conversationId, version ?? 0);
      path = 'outfits/conversations/$conversationId/match/';
    }
    return _postOutfit(path, {
      'prompt': prompt,
      'request_key': requestKey,
      if (itemId != null && conversationId == null)
        'item': itemId
      else if (recommendation != null && conversationId == null)
        'recommendation': recommendation,
      if (version != null && conversationId != null) 'version': version,
    });
  }

  Future<String> generateOutfitPreview(
    String conversationId,
    int version,
  ) async {
    final path = _outfitPreviewPath(conversationId, version);
    final result = await _postOutfit('$path?version=$version', {});
    if (result is Map && result['preview_status'] is String) {
      return result['preview_status'] as String;
    }
    throw const ApiException('Status preview tidak dapat dibaca.');
  }

  Future<dynamic> _postOutfit(String path, Map<String, dynamic> body) async {
    final abort = Completer<void>();
    final request =
        http.AbortableRequest(
            'POST',
            Uri.parse('$baseUrl/api/v1/$path'),
            abortTrigger: abort.future,
          )
          ..headers['Content-Type'] = 'application/json'
          ..body = jsonEncode(body);
    return _sendAuthenticatedMutation(
      request,
      abort,
      timeout: const Duration(seconds: 90),
      subject: 'outfit',
    );
  }

  Future<Uint8List> _getPrivateImage(
    Uri uri, {
    required Set<String> contentTypes,
    required int maxBytes,
  }) async {
    final token = _token;
    final revision = _sessionRevision;
    if (token == null) {
      throw const ApiException('Masuk untuk melihat foto.', statusCode: 401);
    }

    // Use the configured backend and photo ID, never a URL from the payload.
    final abort = Completer<void>();
    final request =
        http.AbortableRequest('GET', uri, abortTrigger: abort.future)
          ..followRedirects = false
          ..headers['Authorization'] = 'Token $token'
          // DRF negotiates a renderer before returning the binary response.
          ..headers['Accept'] = '*/*';

    try {
      final bytes = await _readPrivateImage(request, contentTypes, maxBytes)
          .timeout(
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

  Future<Uint8List> _readPrivateImage(
    http.BaseRequest request,
    Set<String> contentTypes,
    int maxBytes,
  ) async {
    final response = await _client.send(request);
    final contentType = response.headers['content-type']?.split(';').first;
    if (response.statusCode != 200 ||
        !contentTypes.contains(contentType) ||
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
    await _sendAuthenticatedMutation(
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
    final body = await _sendAuthenticatedMutation(request, abort);
    if (body is Map<String, dynamic>) return body;
    throw const ApiException('Respons pakaian tidak valid.');
  }

  Future<dynamic> _sendAuthenticatedMutation(
    http.BaseRequest request,
    Completer<void> abort, {
    Duration timeout = const Duration(seconds: 60),
    String subject = 'lemari',
  }) async {
    final token = _token;
    if (token == null) {
      throw const ApiException('Masuk untuk melanjutkan.', statusCode: 401);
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
            timeout,
            onTimeout: () {
              abort.complete();
              throw ApiException(
                'Waktu habis. Periksa kembali hasil di $subject.',
              );
            },
          );
    } on http.ClientException {
      throw ApiException(
        'Koneksi terputus. Periksa kembali hasil di $subject.',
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
    final value = match?.group(1) ?? response.headers['x-session-id'];
    if (value == null) return;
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
      // Browser tidak mengirim cookie lintas situs; backend membaca session
      // dari header ini untuk klien web.
      if (_sessionId != null && kIsWeb) 'X-Session-Id': _sessionId!,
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
      final code = body is Map && body['code'] is String
          ? body['code'] as String
          : null;
      throw ApiException(message, statusCode: response.statusCode, code: code);
    }

    return body;
  }

  String _extractErrorMessage(dynamic body, int statusCode) {
    if (statusCode == 401) {
      return 'Kamu tidak memiliki akses. Silakan login kembali.';
    }
    if (statusCode == 403) {
      // Pesan bawaan DRF berbahasa Inggris; pesan aplikasi diteruskan.
      final detail = body is Map ? body['detail'] : null;
      if (detail is String &&
          detail.isNotEmpty &&
          !detail.startsWith('You do not have permission') &&
          !detail.startsWith('Authentication credentials') &&
          !detail.startsWith('CSRF')) {
        return detail;
      }
      return 'Kamu tidak memiliki akses untuk tindakan ini.';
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

  /// [remember] `false`: token hanya disimpan di memori sehingga sesi
  /// berakhir saat aplikasi ditutup.
  Future<void> login(
    String email,
    String password, {
    bool remember = true,
  }) async {
    final result = await post('accounts/login/', {
      'email': email,
      'password': password,
    });

    final token = result is Map ? result['token'] : null;

    if (token is! String || token.isEmpty) {
      throw const ApiException('Respons login tidak memiliki token.');
    }

    if (remember) {
      await _storage.write(key: 'auth_token', value: token);
    } else {
      await _storage.delete(key: 'auth_token');
    }
    // Keranjang milik pengguna sebelumnya tidak boleh terbawa.
    _sessionId = null;
    await _saveSession();
    _setToken(token);
  }

  /// Login atau register otomatis menggunakan token Google OAuth.
  /// Mengembalikan `true` jika akun baru saja dibuat, `false` jika akun lama.
  Future<bool> loginWithGoogle({
    String? idToken,
    String? accessToken,
    String location = '',
  }) async {
    final payload = <String, dynamic>{
      if (idToken != null && idToken.isNotEmpty) 'id_token': idToken,
      if (accessToken != null && accessToken.isNotEmpty)
        'access_token': accessToken,
      if (location.trim().isNotEmpty) 'location': location.trim(),
    };
    if (payload.isEmpty) {
      throw const ApiException('Token Google tidak tersedia.');
    }

    final result = await post('accounts/oauth/google/', payload);
    final token = result is Map ? result['token'] : null;

    if (token is! String || token.isEmpty) {
      throw const ApiException('Respons login Google tidak memiliki token.');
    }

    await _storage.write(key: 'auth_token', value: token);
    _sessionId = null;
    await _saveSession();
    _setToken(token);

    return result is Map && result['created'] == true;
  }

  /// Sesi lokal selalu dibersihkan, termasuk saat token sudah tidak valid
  /// di server (401) atau server tidak dapat dihubungi.
  Future<void> logout() async {
    try {
      await post('accounts/logout/', {});
    } catch (_) {
      // Server menolak atau tidak terjangkau; tetap keluar secara lokal.
    } finally {
      try {
        await _storage.delete(key: 'auth_token');
      } catch (_) {}
      _sessionId = null;
      await _saveSession();
      _setToken(null);
    }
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

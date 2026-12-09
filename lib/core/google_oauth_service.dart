import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'api_client.dart';

/// Token hasil autentikasi Google Sign-In yang dikirim ke backend Sirkula.
class GoogleOAuthTokens {
  const GoogleOAuthTokens({this.idToken, this.accessToken});

  final String? idToken;
  final String? accessToken;

  bool get hasToken =>
      (idToken != null && idToken!.isNotEmpty) ||
      (accessToken != null && accessToken!.isNotEmpty);
}

/// Pembungkus [GoogleSignIn] agar mudah dikonfigurasi via `--dart-define`
/// dan mudah di-mock pada widget test.
class GoogleOAuthService {
  GoogleOAuthService({
    String? serverClientId,
    String? webClientId,
    this._googleSignIn,
  }) : _serverClientId = serverClientId ?? _configuredServerClientId,
       _webClientId = webClientId ?? _configuredWebClientId;

  static const _configuredServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );

  static const _configuredWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  final String _serverClientId;
  final String _webClientId;
  GoogleSignIn? _googleSignIn;
  bool _webInitialized = false;
  Future<bool>? _webInitFuture;

  bool get isWebReady => _webInitialized;

  GoogleSignIn _resolveClient() {
    if (_googleSignIn != null) return _googleSignIn!;

    final webId = _webClientId.trim().isNotEmpty
        ? _webClientId.trim()
        : _serverClientId.trim();
    final serverId = _serverClientId.trim();

    if (kIsWeb) {
      _googleSignIn = GoogleSignIn(
        clientId: webId.isEmpty ? null : webId,
        scopes: const ['email', 'profile'],
      );
    } else {
      _googleSignIn = GoogleSignIn(
        serverClientId: serverId.isEmpty ? null : serverId,
        scopes: const ['email', 'profile'],
      );
    }
    return _googleSignIn!;
  }

  /// Memastikan plugin [GoogleSignIn] sudah memanggil `initWithParams()`
  /// sebelum `renderButton()` ditampilkan di Flutter Web.
  /// Mengembalikan `true` jika tombol GIS Web siap dirender.
  Future<bool> ensureInitialized() {
    if (!kIsWeb) {
      _resolveClient();
      return Future<bool>.value(true);
    }
    if (_webInitialized) return Future<bool>.value(true);
    return _webInitFuture ??= _initWeb();
  }

  Future<bool> _initWeb() async {
    try {
      final client = _resolveClient();
      // Memicu `GoogleSignIn._ensureInitialized()` -> `initWithParams()` dan
      // menghubungkan `userDataEvents` ke `onCurrentUserChanged` tanpa
      // memunculkan prompt One-Tap otomatis.
      await client.isSignedIn();
      _webInitialized = true;
      return true;
    } catch (_) {
      _webInitFuture = null;
      return false;
    }
  }

  /// Stream hasil autentikasi dari tombol GIS resmi di Flutter Web.
  Stream<GoogleOAuthTokens> get onWebSignIn {
    final client = _resolveClient();
    return client.onCurrentUserChanged.asyncExpand((account) async* {
      if (account == null) return;
      final auth = await account.authentication;
      final tokens = GoogleOAuthTokens(
        idToken: auth.idToken,
        accessToken: auth.accessToken,
      );
      if (tokens.hasToken) {
        yield tokens;
      }
    });
  }

  /// Membuka alur Google Sign-In. Mengembalikan `null` jika pengguna membatalkan.
  Future<GoogleOAuthTokens?> signIn() async {
    if (kIsWeb && !await ensureInitialized()) {
      throw const ApiException(
        'Google Sign-In belum dikonfigurasi untuk Web. Atur GOOGLE_WEB_CLIENT_ID terlebih dahulu.',
      );
    }
    final client = _resolveClient();
    try {
      final account = await client.signIn();
      if (account == null) return null;

      final auth = await account.authentication;
      final tokens = GoogleOAuthTokens(
        idToken: auth.idToken,
        accessToken: auth.accessToken,
      );
      if (!tokens.hasToken) {
        throw const ApiException(
          'Token Google tidak diterima. Pastikan GOOGLE_SERVER_CLIENT_ID sudah diatur.',
        );
      }
      return tokens;
    } on ApiException {
      rethrow;
    } on PlatformException catch (e) {
      if (e.code == GoogleSignIn.kSignInCanceledError) {
        return null;
      }
      if (e.code == GoogleSignIn.kNetworkError) {
        throw const ApiException(
          'Koneksi bermasalah saat menghubungi Google. Coba lagi.',
        );
      }
      throw const ApiException(
        'Gagal masuk dengan Google. Periksa konfigurasi Google OAuth.',
      );
    } catch (_) {
      throw const ApiException('Gagal masuk dengan Google. Silakan coba lagi.');
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn?.signOut();
    } catch (_) {
      // Abaikan kegagalan signOut Google agar proses logout lokal tetap berjalan.
    }
  }
}

import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/google_oauth_service.dart';
import '../../core/google_oauth_web_button.dart';
import 'auth_widgets.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.api, this.googleAuth});
  final ApiClient api;
  final GoogleOAuthService? googleAuth;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final GoogleOAuthService _googleAuth =
      widget.googleAuth ?? GoogleOAuthService();
  StreamSubscription<GoogleOAuthTokens>? _webAuthSub;
  bool _remember = false;
  bool _hidePassword = true;
  bool _busy = false;
  bool _googleBusy = false;
  bool _webButtonReady = false;
  String? _error;

  bool get _anyBusy => _busy || _googleBusy;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _webButtonReady = _googleAuth.isWebReady;
      _webAuthSub = _googleAuth.onWebSignIn.listen(
        _completeGoogleAuth,
        onError: (_) {
          if (mounted) {
            setState(() => _error = 'Login dengan Google gagal. Silakan coba lagi.');
          }
        },
      );
      unawaited(_initWebGoogleSignIn());
    }
  }

  Future<void> _initWebGoogleSignIn() async {
    final ready = await _googleAuth.ensureInitialized();
    if (mounted && ready && !_webButtonReady) {
      setState(() => _webButtonReady = true);
    }
  }

  @override
  void dispose() {
    _webAuthSub?.cancel();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _busy = true; _error = null; });
    try {
      await widget.api.login(
        _email.text.trim(),
        _password.text,
        remember: _remember,
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Login gagal. Silakan coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _completeGoogleAuth(GoogleOAuthTokens tokens) async {
    if (_anyBusy) return;
    setState(() { _googleBusy = true; _error = null; });
    try {
      await widget.api.loginWithGoogle(
        idToken: tokens.idToken,
        accessToken: tokens.accessToken,
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Login dengan Google gagal. Silakan coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _loginWithGoogle() async {
    setState(() { _googleBusy = true; _error = null; });
    try {
      final tokens = await _googleAuth.signIn();
      if (tokens == null) return;
      await widget.api.loginWithGoogle(
        idToken: tokens.idToken,
        accessToken: tokens.accessToken,
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Login dengan Google gagal. Silakan coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Widget _buildGoogleButton() {
    if (kIsWeb && !_googleBusy && _webButtonReady) {
      final webButton = buildGoogleWebButton(isRegister: false);
      if (webButton != null) {
        return Center(child: SizedBox(height: 44, child: webButton));
      }
    }
    return googleAuthButton(
      label: 'Lanjutkan dengan Google',
      busy: _googleBusy,
      onPressed: _anyBusy ? null : _loginWithGoogle,
    );
  }

  @override
  Widget build(BuildContext context) {
    // y positions below are taken from the "Login" Figma frame (402 x 874).
    return AuthScaffold(
      cardTop: 286,
      children: authFlow(286, [
        AuthItem(358, 30.2, Center(child: sirkulaLogo())),
        AuthItem(
          427.8,
          24,
          Text(
            'Welcome Back!',
            textAlign: TextAlign.center,
            style: authStyle(size: 24, weight: FontWeight.w600, color: sirkulaInk),
          ),
        ),
        AuthItem(
          459.4,
          12,
          Text(
            'Login to Continue',
            textAlign: TextAlign.center,
            style: authStyle(size: 12, color: sirkulaBody),
          ),
        ),
        AuthItem(
          506.2,
          88,
          Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                authTextField(
                  controller: _email,
                  hint: 'Email',
                  icon: AuthIconKind.mail,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: (v) => v == null || !v.contains('@') ? 'Masukkan email yang valid.' : null,
                ),
                const SizedBox(height: 8),
                authTextField(
                  controller: _password,
                  hint: 'Password',
                  icon: AuthIconKind.key,
                  obscure: _hidePassword,
                  textInputAction: TextInputAction.done,
                  suffix: authEyeToggle(
                    hidden: _hidePassword,
                    onTap: () => setState(() => _hidePassword = !_hidePassword),
                  ),
                  validator: (v) => v == null || v.isEmpty ? 'Password wajib diisi.' : null,
                ),
              ],
            ),
          ),
        ),
        AuthItem(
          599.2,
          32,
          AuthCheckbox(
            value: _remember,
            label: 'Ingat Saya',
            onChanged: (v) => setState(() => _remember = v),
          ),
        ),
        if (_error != null) AuthItem(631.2, 0, authErrorText(_error!)),
        AuthItem(
          649.9,
          32,
          authLinkRow(
            prefix: 'Belum punya akun?',
            link: 'Register.',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => RegisterPage(api: widget.api)),
            ),
          ),
        ),
        AuthItem(
          706.2,
          40,
          primaryAuthButton(
            label: 'Login',
            busy: _busy,
            onPressed: _anyBusy ? null : _login,
          ),
        ),
        AuthItem(758.2, 20, authOrDivider()),
        AuthItem(790.2, 44, _buildGoogleButton()),
      ]),
    );
  }
}

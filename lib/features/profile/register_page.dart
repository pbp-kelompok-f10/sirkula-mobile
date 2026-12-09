import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/google_oauth_service.dart';
import '../../core/google_oauth_web_button.dart';
import 'auth_widgets.dart';
import 'login_page.dart';
import 'register_address_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, required this.api, this.googleAuth});
  final ApiClient api;
  final GoogleOAuthService? googleAuth;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late final GoogleOAuthService _googleAuth =
      widget.googleAuth ?? GoogleOAuthService();
  StreamSubscription<GoogleOAuthTokens>? _webAuthSub;
  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _googleBusy = false;
  bool _webButtonReady = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _webButtonReady = _googleAuth.isWebReady;
      _webAuthSub = _googleAuth.onWebSignIn.listen(
        _completeGoogleAuth,
        onError: (_) {
          if (mounted) {
            setState(() => _error = 'Daftar dengan Google gagal. Silakan coba lagi.');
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
    _name.dispose(); _email.dispose(); _password.dispose(); _confirm.dispose();
    super.dispose();
  }

  void _next() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RegisterAddressPage(
          api: widget.api,
          fullName: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
        ),
      ),
    );
  }

  Future<void> _completeGoogleAuth(GoogleOAuthTokens tokens) async {
    if (_googleBusy) return;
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
        setState(() => _error = 'Daftar dengan Google gagal. Silakan coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _registerWithGoogle() async {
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
        setState(() => _error = 'Daftar dengan Google gagal. Silakan coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Widget _buildGoogleButton() {
    if (kIsWeb && !_googleBusy && _webButtonReady) {
      final webButton = buildGoogleWebButton(isRegister: true);
      if (webButton != null) {
        return Center(child: SizedBox(height: 44, child: webButton));
      }
    }
    return googleAuthButton(
      label: 'Daftar dengan Google',
      busy: _googleBusy,
      onPressed: _googleBusy ? null : _registerWithGoogle,
    );
  }

  @override
  Widget build(BuildContext context) {
    // y positions below are taken from the "Register" Figma frame (402 x 874).
    return AuthScaffold(
      cardTop: 222,
      children: authFlow(222, [
        AuthItem(295, 30.2, Center(child: sirkulaLogo())),
        AuthItem(
          363.3,
          24,
          Text(
            'Register',
            textAlign: TextAlign.center,
            style: authStyle(size: 24, weight: FontWeight.w600, color: sirkulaInk),
          ),
        ),
        AuthItem(
          425.2,
          184,
          Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                authTextField(
                  controller: _name,
                  hint: 'Full Name',
                  icon: AuthIconKind.person,
                  textInputAction: TextInputAction.next,
                  validator: (v) => v == null || v.trim().isEmpty ? 'Nama lengkap wajib diisi.' : null,
                ),
                const SizedBox(height: 8),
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
                  textInputAction: TextInputAction.next,
                  suffix: authEyeToggle(
                    hidden: _hidePassword,
                    onTap: () => setState(() => _hidePassword = !_hidePassword),
                  ),
                  validator: (v) => v == null || v.length < 8 ? 'Password minimal 8 karakter.' : null,
                ),
                const SizedBox(height: 8),
                // The design has no leading icon on the confirmation field.
                authTextField(
                  controller: _confirm,
                  hint: 'Confirm Password',
                  obscure: _hideConfirm,
                  textInputAction: TextInputAction.done,
                  suffix: authEyeToggle(
                    hidden: _hideConfirm,
                    onTap: () => setState(() => _hideConfirm = !_hideConfirm),
                  ),
                  validator: (v) => v != _password.text ? 'Konfirmasi password tidak sama.' : null,
                ),
              ],
            ),
          ),
        ),
        if (_error != null) AuthItem(616.0, 0, authErrorText(_error!)),
        AuthItem(
          634.9,
          32,
          authLinkRow(
            prefix: 'Sudah punya akun?',
            link: 'Login.',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => LoginPage(api: widget.api)),
            ),
          ),
        ),
        AuthItem(
          691.2,
          40,
          primaryAuthButton(
            label: 'Next',
            trailing: AuthIconKind.chevronRight,
            onPressed: _googleBusy ? null : _next,
          ),
        ),
        AuthItem(743.2, 20, authOrDivider()),
        AuthItem(775.2, 44, _buildGoogleButton()),
      ]),
    );
  }
}

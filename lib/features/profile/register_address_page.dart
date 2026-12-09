import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import 'auth_widgets.dart';
import 'login_page.dart';

class RegisterAddressPage extends StatefulWidget {
  const RegisterAddressPage({
    super.key,
    required this.api,
    required this.fullName,
    required this.email,
    required this.password,
  });
  final ApiClient api;
  final String fullName;
  final String email;
  final String password;

  @override
  State<RegisterAddressPage> createState() => _RegisterAddressPageState();
}

class _RegisterAddressPageState extends State<RegisterAddressPage> {
  final _address = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_address.text.trim().isEmpty) {
      setState(() => _error = 'Detail alamat wajib diisi.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await widget.api.register(
        fullName: widget.fullName,
        email: widget.email,
        password: widget.password,
        location: _address.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pendaftaran berhasil. Silakan login.')),
      );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => LoginPage(api: widget.api)),
        (route) => route.isFirst,
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Pendaftaran gagal. Silakan coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // y positions below are taken from the "Register Alamat" Figma frame (402 x 874).
    return AuthScaffold(
      cardTop: 181,
      regularWordmark: true,
      children: authFlow(181, [
        AuthItem(256, 30.2, Center(child: sirkulaLogo())),
        AuthItem(
          325.8,
          24,
          Text(
            'Where Do you Leave?',
            textAlign: TextAlign.center,
            style: authStyle(size: 24, weight: FontWeight.w600, color: sirkulaInk),
          ),
        ),
        const AuthItem(386.2, 191, AuthMapPreview()),
        AuthItem(
          589.2,
          40,
          authTextField(
            controller: _address,
            hint: 'Address Detail',
            icon: AuthIconKind.pin,
            suffix: authStaticIcon(AuthIconKind.chevronDown),
            textInputAction: TextInputAction.done,
            maxLines: 2,
          ),
        ),
        if (_error != null) AuthItem(629.2, 0, authErrorText(_error!)),
        AuthItem(
          654.9,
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
          711.2,
          40,
          primaryAuthButton(label: 'Register', busy: _busy, onPressed: _busy ? null : _register),
        ),
      ]),
    );
  }
}

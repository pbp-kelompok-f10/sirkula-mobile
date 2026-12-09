import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/layout/layout.dart';

/// Ganti password lewat `POST accounts/password/`.
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _oldPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _oldPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.api.post('accounts/password/', {
        'old_password': _oldPassword.text,
        'new_password': _newPassword.text,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password berhasil diubah.')),
      );
      Navigator.of(context).pop();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Password belum bisa diubah. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SirkulaPage(
      header: const SirkulaHeader(title: 'Keamanan akun'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Gunakan password yang kuat dan belum pernah dipakai di '
                'tempat lain. Akun yang dibuat lewat Google boleh mengisi '
                'password lama dengan apa saja.',
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _oldPassword,
                enabled: !_submitting,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password lama'),
                validator: (value) =>
                    (value ?? '').isEmpty ? 'Password lama wajib diisi.' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _newPassword,
                enabled: !_submitting,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password baru'),
                validator: (value) => (value ?? '').length < 8
                    ? 'Password baru minimal 8 karakter.'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirmPassword,
                enabled: !_submitting,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Ulangi password baru',
                ),
                validator: (value) => value != _newPassword.text
                    ? 'Konfirmasi password tidak sama.'
                    : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: Text(_submitting ? 'Menyimpan...' : 'Simpan password'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

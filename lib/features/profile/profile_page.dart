
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.api});

  final ApiClient api;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _loginFormKey = GlobalKey<FormState>();
  final _registerFormKey = GlobalKey<FormState>();

  final _email = TextEditingController();
  final _password = TextEditingController();
  final _fullName = TextEditingController();
  final _location = TextEditingController();

  final _editFormKey = GlobalKey<FormState>();
  final _editFullName = TextEditingController();
  final _editDisplayName = TextEditingController();
  final _editBio = TextEditingController();
  final _editLocation = TextEditingController();

  bool _isEditing = false;
  bool _isAvatarHovered = false;

  Map<String, dynamic>? _profile;
  String? _error;
  String? _success;

  bool _loading = false;
  bool _submitting = false;
  bool _obscurePassword = true;
  bool _showRegister = false;

  int _request = 0;
  late bool _authenticated;

  @override
  void initState() {
    super.initState();
    _authenticated = widget.api.isAuthenticated;
    widget.api.addListener(_onApiChanged);
    if (_authenticated) _loadProfile();
  }

  void _startEditing() {
    _editFullName.text = _value('full_name');
    _editDisplayName.text = _value('display_name');
    _editBio.text = _value('bio');
    _editLocation.text = _value('location');

    setState(() {
      _isEditing = true;
      _error = null;
      _success = null;
    });
  }

  Future<void> _saveProfile() async {
    if (!_editFormKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
      _success = null;
    });

    try {
      final result = await widget.api.patch(
        'accounts/profile/',
        {
          'full_name': _editFullName.text.trim(),
          'display_name': _editDisplayName.text.trim(),
          'bio': _editBio.text.trim(),
          'location': _editLocation.text.trim(),
        },
      );

      if (result is! Map) {
        throw const FormatException('Format profil tidak dikenali.');
      }

      if (!mounted) return;

      setState(() {
        _profile = Map<String, dynamic>.from(result);
        _isEditing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui!'),
          duration: Duration(seconds: 3),
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Gagal memperbarui profil: $error');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _pickAndUploadAvatar() async {
  try {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    // Kalau pengguna membatalkan pemilihan gambar.
    if (image == null) return;

    final bytes = await image.readAsBytes();

    // Batas ukuran avatar dari backend: 2 MB.
    if (bytes.length > 2 * 1024 * 1024) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ukuran foto maksimal 2 MB.')),
      );
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final result = await widget.api.uploadAvatar(
      bytes,
      image.name,
    );
    debugPrint('HASIL UPLOAD AVATAR: $result');

    if (result is! Map) {
      throw const FormatException('Format profil tidak dikenali.');
    }

    if (!mounted) return;

    setState(() {
      _profile = Map<String, dynamic>.from(result);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Foto profil berhasil diperbarui!'),
        duration: Duration(seconds: 3),
      ),
    );
  } catch (error) {
    if (mounted) {
      setState(() {
        _error = 'Gagal mengunggah foto: $error';
      });
    }
  } finally {
    if (mounted) {
      setState(() => _submitting = false);
    }
  }
  }

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api) {
      oldWidget.api.removeListener(_onApiChanged);
      _request++;
      _authenticated = widget.api.isAuthenticated;
      _profile = null;
      _error = null;
      _loading = false;
      widget.api.addListener(_onApiChanged);
      if (_authenticated) _loadProfile();
    }
  }

  void _onApiChanged() {
    final authenticated = widget.api.isAuthenticated;
    if (authenticated == _authenticated) return;

    _authenticated = authenticated;
    _request++;

    if (!mounted) return;

    setState(() {
      _profile = null;
      _error = null;
      _loading = false;
    });

    if (authenticated) _loadProfile();
  }

  Future<void> _loadProfile() async {
    final request = ++_request;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await widget.api.get('accounts/profile/');

      if (data is! Map) {
        throw const FormatException('Format profil tidak dikenali.');
      }

      if (!mounted || request != _request) return;

      setState(() => _profile = Map<String, dynamic>.from(data));
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() => _error = 'Gagal memuat profil: $error');
    } finally {
      if (mounted && request == _request) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _login() async {
    if (!_loginFormKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
      _success = null;
    });

    try {
      await widget.api.login(_email.text.trim(), _password.text);
      _password.clear();

      if (mounted && widget.api.isAuthenticated && !_authenticated) {
        _onApiChanged();
      }
    } catch (error) {
      if (mounted) setState(() => _error = 'Gagal masuk: $error');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _register() async {
    if (!_registerFormKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
      _success = null;
    });

    try {
      await widget.api.register(
        fullName: _fullName.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        location: _location.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _showRegister = false;
        _success = 'Registrasi berhasil! Silakan masuk dengan akunmu.';
        _password.clear();
      });
    } catch (error) {
      if (mounted) setState(() => _error = 'Gagal mendaftar: $error');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _logout() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await widget.api.logout();

      if (mounted && widget.api.isAuthenticated != _authenticated) {
        _onApiChanged();
      }
    } catch (error) {
      if (mounted) setState(() => _error = 'Gagal keluar: $error');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  void dispose() {
    _request++;
    widget.api.removeListener(_onApiChanged);
    _email.dispose();
    _password.dispose();
    _fullName.dispose();
    _location.dispose();
    _editFullName.dispose();
    _editDisplayName.dispose();
    _editBio.dispose();
    _editLocation.dispose();
    super.dispose();
  }

  String _value(String key) => _profile?[key]?.toString().trim() ?? '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _authenticated
                ? (_isEditing
                    ? _buildEditProfile(theme)
                    : _buildProfile(theme))
                : _showRegister
                    ? _buildRegister(theme)
                    : _buildLogin(theme),
          ),
        ),
      ),
    );
  }

  Widget _buildLogin(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _loginFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              Icons.account_circle_outlined,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 20),
            Text(
              'Masuk ke Sirkula',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Masuk untuk melihat profil dan menggunakan akunmu.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            TextFormField(
              controller: _email,
              enabled: !_submitting,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value == null || value.trim().isEmpty
                      ? 'Masukkan email.'
                      : null,
            ),
            const SizedBox(height: 16),
            _passwordField(),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            if (_success != null) ...[
              const SizedBox(height: 12),
              Text(
                _success!,
                style: TextStyle(color: theme.colorScheme.primary),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitting ? null : _login,
              child: Text(_submitting ? 'Sedang masuk...' : 'Masuk'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _submitting
                  ? null
                  : () => setState(() {
                        _showRegister = true;
                        _error = null;
                        _success = null;
                      }),
              child: const Text('Belum punya akun? Daftar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegister(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _registerFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              Icons.person_add_alt_1,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 20),
            Text(
              'Buat Akun Sirkula',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            TextFormField(
              controller: _fullName,
              enabled: !_submitting,
              decoration: const InputDecoration(
                labelText: 'Nama lengkap',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value == null || value.trim().length < 2
                      ? 'Nama minimal 2 karakter.'
                      : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              enabled: !_submitting,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Masukkan email.';
                }
                if (!value.trim().contains('@')) {
                  return 'Format email tidak valid.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _passwordField(),
            const SizedBox(height: 16),
            TextFormField(
              controller: _location,
              enabled: !_submitting,
              decoration: const InputDecoration(
                labelText: 'Lokasi (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitting ? null : _register,
              child: Text(_submitting ? 'Sedang mendaftar...' : 'Daftar'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _submitting
                  ? null
                  : () => setState(() {
                        _showRegister = false;
                        _error = null;
                      }),
              child: const Text('Sudah punya akun? Masuk'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _passwordField() {
    return TextFormField(
      controller: _password,
      enabled: !_submitting,
      obscureText: _obscurePassword,
      autofillHints: const [AutofillHints.password],
      onFieldSubmitted: (_) {
        if (!_submitting && !_showRegister) _login();
      },
      decoration: InputDecoration(
        labelText: 'Kata sandi',
        border: const OutlineInputBorder(),
        suffixIcon: IconButton(
          tooltip: _obscurePassword
              ? 'Tampilkan kata sandi'
              : 'Sembunyikan kata sandi',
          onPressed: () =>
              setState(() => _obscurePassword = !_obscurePassword),
          icon: Icon(
            _obscurePassword
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        ),
      ),
      validator: (value) =>
          value == null || value.isEmpty ? 'Masukkan kata sandi.' : null,
    );
  }

  Widget _buildEditProfile(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _editFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Edit Profil',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),

            TextFormField(
              controller: _editFullName,
              enabled: !_submitting,
              decoration: const InputDecoration(
                labelText: 'Nama lengkap',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value == null || value.trim().length < 2
                      ? 'Nama minimal 2 karakter.'
                      : null,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _editDisplayName,
              enabled: !_submitting,
              decoration: const InputDecoration(
                labelText: 'Nama tampilan',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _editBio,
              enabled: !_submitting,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Bio',
                hintText: 'Ceritakan sedikit tentang dirimu...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _editLocation,
              enabled: !_submitting,
              decoration: const InputDecoration(
                labelText: 'Lokasi',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),

            FilledButton(
              onPressed: _submitting ? null : _saveProfile,
              child: Text(
                _submitting ? 'Menyimpan...' : 'Simpan Perubahan',
              ),
            ),
            const SizedBox(height: 8),

            TextButton(
              onPressed: _submitting
                  ? null
                  : () => setState(() {
                        _isEditing = false;
                        _error = null;
                      }),
              child: const Text('Batal'),
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  
// Widget _buildProfile(ThemeData theme) {
//   if (_loading) {
//     return const Center(child: CircularProgressIndicator());
//   }

//   if (_profile == null) {
//     return Center(
//       child: Padding(
//         padding: const EdgeInsets.all(24),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text(
//               _error ?? 'Profil belum tersedia.',
//               textAlign: TextAlign.center,
//             ),
//             const SizedBox(height: 16),
//             FilledButton.tonal(
//               onPressed: _loadProfile,
//               child: const Text('Coba lagi'),
//             ),
//             const SizedBox(height: 8),
//             TextButton(
//               onPressed: _submitting ? null : _logout,
//               child: const Text('Keluar'),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   final displayName = _value('display_name');
//   final fullName = _value('full_name');
//   final username = _value('username');
//   final name = displayName.isNotEmpty
//       ? displayName
//       : (fullName.isNotEmpty ? fullName : username);

//   final avatar = _value('avatar');
//   final avatarUrl = avatar.isEmpty
//       ? null
//       : Uri.tryParse(widget.api.baseUrl)?.resolve(avatar).toString();

//   return ListView(
//     padding: const EdgeInsets.all(24),
//     children: [
//       Column(
//         crossAxisAlignment: CrossAxisAlignment.center,
//         children: [
//           CircleAvatar(
//             radius: 40,
//             backgroundColor: theme.colorScheme.primaryContainer,
//             foregroundColor: theme.colorScheme.onPrimaryContainer,
//             foregroundImage:
//                 avatarUrl == null ? null : NetworkImage(avatarUrl),
//             child: avatarUrl == null
//                 ? const Icon(Icons.person_outline, size: 40)
//                 : null,
//           ),
//           const SizedBox(height: 8),
//           TextButton.icon(
//             onPressed: _submitting ? null : _pickAndUploadAvatar,
//             icon: const Icon(Icons.camera_alt_outlined),
//             label: const Text('Ubah Foto Profil'),
//           ),
//           const SizedBox(height: 16),
//           Text(
//             name.isEmpty ? 'Profil' : name,
//             textAlign: TextAlign.center,
//             style: theme.textTheme.headlineSmall,
//           ),
//           if (_value('email').isNotEmpty) ...[
//             const SizedBox(height: 4),
//             Text(
//               _value('email'),
//               textAlign: TextAlign.center,
//             ),
//           ],
//         ],
//       ),
//       const SizedBox(height: 28),
//       FilledButton.tonalIcon(
//         onPressed: _submitting ? null : _startEditing,
//         icon: const Icon(Icons.edit),
//         label: const Text('Edit Profil'),
//       ),
//       const SizedBox(height: 24),
//       Text('Informasi profil', style: theme.textTheme.titleMedium),
//       const SizedBox(height: 8),
//       _profileField('Nama lengkap', fullName),
//       _profileField('Nama pengguna', username),
//       _profileField('Lokasi', _value('location')),
//       _profileField('Bio', _value('bio')),
//       _profileField('Skor reputasi', _value('reputation_score')),
//       _profileField('Skor kualitas barang', _value('item_quality_score')),
//       _profileField(
//         'Transaksi berhasil',
//         _value('successful_transactions'),
//       ),
//       if (_error != null) ...[
//         const SizedBox(height: 16),
//         Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
//       ],
//       const SizedBox(height: 24),
//       OutlinedButton.icon(
//         onPressed: _submitting ? null : _logout,
//         icon: const Icon(Icons.logout),
//         label: Text(_submitting ? 'Sedang keluar...' : 'Keluar'),
//       ),
//     ],
//   );
// }

Widget _buildProfile(ThemeData theme) {
  if (_loading) {
    return const Center(child: CircularProgressIndicator());
  }

  if (_profile == null) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error ?? 'Profil belum tersedia.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: _loadProfile,
              child: const Text('Coba lagi'),
            ),
            TextButton(
              onPressed: _submitting ? null : _logout,
              child: const Text('Keluar'),
            ),
          ],
        ),
      ),
    );
  }

  const darkGreen = Color(0xFF204D38);
  const lightGreen = Color(0xFFE5F3EB);
  const backgroundColor = Color(0xFFFFFEFA);
  const borderColor = Color(0xFFDCE8DE);
  const secondaryText = Color(0xFF858C86);

  final displayName = _value('display_name');
  final fullName = _value('full_name');
  final username = _value('username');

  final name = displayName.isNotEmpty
      ? displayName
      : (fullName.isNotEmpty ? fullName : username);

  final location = _value('location');

  final avatar = _value('avatar');
  final avatarUrl = avatar.isEmpty
      ? null
      : Uri.tryParse(widget.api.baseUrl)?.resolve(avatar).toString();

  return Container(
    color: backgroundColor,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
      children: [
        // HEADER
        const Text(
          'Profile Saya',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.bold,
            color: darkGreen,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Ruang kecil untuk langkah baikmu.',
          style: TextStyle(fontSize: 15, color: secondaryText),
        ),

        const SizedBox(height: 28),

        // FOTO DAN INFORMASI PENGGUNA
        Row(
          children: [
            Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        setState(() => _isAvatarHovered = true);
      },
      onExit: (_) {
        setState(() => _isAvatarHovered = false);
      },
      child: GestureDetector(
        onTap: _submitting ? null : _pickAndUploadAvatar,
        child: SizedBox(
          width: 78,
          height: 78,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircleAvatar(
                radius: 39,
                backgroundColor: lightGreen,
                foregroundImage: avatarUrl == null
                    ? null
                    : NetworkImage(avatarUrl),
                child: avatarUrl == null
                    ? const Icon(
                        Icons.person_outline,
                        size: 42,
                        color: darkGreen,
                      )
                    : null,
              ),

              // Overlay gelap saat hover
              AnimatedOpacity(
                opacity: _isAvatarHovered ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.camera_alt_outlined,
                        color: Colors.white,
                        size: 23,
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Ubah Profil',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),

    const SizedBox(height: 5),

    const Text(
      'Ubah Profil',
      style: TextStyle(
        fontSize: 11,
        color: darkGreen,
        fontWeight: FontWeight.w600,
      ),
    ),
  ],
),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.isEmpty ? 'Pengguna Sirkula' : name,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: darkGreen,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: darkGreen,
                        size: 22,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          location.isEmpty ? 'Lokasi belum diatur' : location,
                          style: const TextStyle(
                            fontSize: 15,
                            color: secondaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 26),

        // EDIT PROFILE
        SizedBox(
          height: 52,
          child: OutlinedButton(
            onPressed: _submitting ? null : _startEditing,
            style: OutlinedButton.styleFrom(
              foregroundColor: darkGreen,
              side: const BorderSide(color: darkGreen, width: 1.8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text(
              'Edit Profile',
              style: TextStyle(fontSize: 17),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // LEMARI VIRTUAL
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 16,
          ),
          decoration: BoxDecoration(
            color: lightGreen,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.checkroom_outlined,
                color: darkGreen,
                size: 36,
              ),
              const SizedBox(width: 18),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lemari virtual',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: darkGreen,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Kelola koleksi pakaianmu',
                      style: TextStyle(
                        fontSize: 14,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const Text(
                'Kelola →',
                style: TextStyle(
                  color: darkGreen,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 38),

        // AKTIVITAS SAYA
        _profileMenuSection(
          'Aktivitas Saya',
          [
            _profileMenuRow(
              Icons.swap_horiz,
              'Ajuan barter',
            ),
            _profileMenuRow(
              Icons.shopping_bag_outlined,
              'Pesanan thrift',
            ),
            _profileMenuRow(
              Icons.bookmark_border,
              'Barang disimpan',
            ),
          ],
          borderColor,
          darkGreen,
        ),

        const SizedBox(height: 38),

        // PENGATURAN AKUN
        _profileMenuSection(
          'Pengaturan Akun',
          [
            _profileMenuRow(
              Icons.person_outline,
              'Informasi pribadi',
            ),
            _profileMenuRow(
              Icons.location_on_outlined,
              'Alamat saya',
            ),
            _profileMenuRow(
              Icons.verified_user_outlined,
              'Keamanan akun',
            ),
          ],
          borderColor,
          darkGreen,
        ),

        const SizedBox(height: 38),

        // BANTUAN DAN INFORMASI
        _profileMenuSection(
          'Bantuan & Informasi',
          [
            _profileMenuRow(
              Icons.send_outlined,
              'Pusat bantuan',
            ),
            _profileMenuRow(
              Icons.info_outline,
              'Tentang Sirkula',
            ),
          ],
          borderColor,
          darkGreen,
        ),

        const SizedBox(height: 28),

        // LOGOUT
        SizedBox(
          height: 56,
          child: OutlinedButton(
            onPressed: _submitting ? null : _logout,
            style: OutlinedButton.styleFrom(
              foregroundColor: darkGreen,
              side: const BorderSide(color: darkGreen, width: 1.8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: Text(
              _submitting ? 'Sedang keluar...' : 'Keluar Akun',
              style: const TextStyle(fontSize: 18),
            ),
          ),
        ),

        const SizedBox(height: 22),

        const Center(
          child: Text(
            'Sirkula.  •  Langkah kecil, dampak besar.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: secondaryText,
              fontSize: 13,
            ),
          ),
        ),

        if (_error != null) ...[
          const SizedBox(height: 16),
          Text(
            _error!,
            style: TextStyle(color: theme.colorScheme.error),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    ),
  );
}

// KOMPONEN KARTU MENU PROFILE
Widget _profileMenuSection(
  String title,
  List<Widget> items,
  Color borderColor,
  Color darkGreen,
) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.bold,
          color: darkGreen,
        ),
      ),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: borderColor, width: 1.3),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(children: items),
      ),
    ],
  );
}

// KOMPONEN BARIS MENU
Widget _profileMenuRow(
  IconData icon,
  String title,
) {
  const darkGreen = Color(0xFF204D38);
  const borderColor = Color(0xFFDCE8DE);

  return SizedBox(
    height: 76,
    child: Row(
      children: [
        Icon(icon, size: 27, color: darkGreen),
        const SizedBox(width: 22),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: darkGreen,
            ),
          ),
        ),
        const Icon(
          Icons.arrow_forward,
          color: darkGreen,
          size: 25,
        ),
      ],
    ),
  );
}


  Widget _profileField(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(value),
    );
  }
}

import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/layout/layout.dart';
import 'package:sirkula_mobile/features/discovery/discovery_page.dart';
import 'package:sirkula_mobile/features/marketplace/seller_products_page.dart';
import 'package:sirkula_mobile/features/profile/change_password_page.dart';
import 'package:sirkula_mobile/features/profile/profile_info_sheets.dart';
import 'package:sirkula_mobile/features/profile/reviews_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.api,
    this.onOpenWardrobe,
    this.onOpenBarter,
    this.onOpenThrift,
  });

  final ApiClient api;

  /// Pindah tab di `AppShell`; null bila halaman dibuka tanpa navbar.
  final VoidCallback? onOpenWardrobe;
  final VoidCallback? onOpenBarter;
  final VoidCallback? onOpenThrift;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _editFormKey = GlobalKey<FormState>();
  final _editFullName = TextEditingController();
  final _editDisplayName = TextEditingController();
  final _editBio = TextEditingController();
  final _editLocation = TextEditingController();

  bool _isEditing = false;
  bool _isAvatarHovered = false;

  Map<String, dynamic>? _profile;
  String? _error;

  bool _loading = false;
  bool _submitting = false;

  int _request = 0;
  late bool _authenticated;

  @override
  void initState() {
    super.initState();
    _authenticated = widget.api.isAuthenticated;
    widget.api.addListener(_onApiChanged);
    if (_authenticated) _loadProfile();
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _openAddresses() => _push(
    SirkulaPage(
      header: const SirkulaHeader(title: 'Alamat saya'),
      body: DiscoveryPage(api: widget.api),
    ),
  );

  void _startEditing() {
    _editFullName.text = _value('full_name');
    _editDisplayName.text = _value('display_name');
    _editBio.text = _value('bio');
    _editLocation.text = _value('location');

    setState(() {
      _isEditing = true;
      _error = null;
    });
  }

  Future<void> _saveProfile() async {
    if (!_editFormKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final result = await widget.api.patch('accounts/profile/', {
        'full_name': _editFullName.text.trim(),
        'display_name': _editDisplayName.text.trim(),
        'bio': _editBio.text.trim(),
        'location': _editLocation.text.trim(),
      });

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

      final result = await widget.api.uploadAvatar(bytes, image.name);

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
        final message = 'Gagal mengunggah foto: $error';
        setState(() => _error = message);
        // Pesan di dasar halaman bisa tidak terlihat; tampilkan juga di atas.
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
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

    // Sudah berada di dalam Scaffold milik AppShell; cukup permukaan Material.
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _authenticated
                ? (_isEditing ? _buildEditProfile(theme) : _buildProfile(theme))
                : const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Masuk untuk melihat profil.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
          ),
        ),
      ),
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
              validator: (value) => value == null || value.trim().length < 2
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
              child: Text(_submitting ? 'Menyimpan...' : 'Simpan Perubahan'),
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
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
          ],
        ),
      ),
    );
  }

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
    final bio = _value('bio');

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
                              onForegroundImageError: avatarUrl == null
                                  ? null
                                  : (_, _) {},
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
                    if (bio.isNotEmpty) ...[
                      const SizedBox(height: 7),
                      Text(
                        bio,
                        style: const TextStyle(
                          fontSize: 14,
                          color: secondaryText,
                        ),
                      ),
                    ],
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
              child: const Text('Edit Profile', style: TextStyle(fontSize: 17)),
            ),
          ),

          const SizedBox(height: 16),

          // LEMARI VIRTUAL
          Material(
            color: lightGreen,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: widget.onOpenWardrobe,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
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
                widget.onOpenBarter,
              ),
              _profileMenuRow(
                Icons.shopping_bag_outlined,
                'Pesanan thrift',
                widget.onOpenThrift,
              ),
              _profileMenuRow(
                Icons.inventory_2_outlined,
                'Produk saya',
                () => _push(SellerProductsPage(api: widget.api)),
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
                _submitting ? null : _startEditing,
              ),
              _profileMenuRow(
                Icons.location_on_outlined,
                'Alamat saya',
                _openAddresses,
              ),
              _profileMenuRow(
                Icons.verified_user_outlined,
                'Keamanan akun',
                () => _push(ChangePasswordPage(api: widget.api)),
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
                () => showHelpCenterSheet(context),
              ),
              _profileMenuRow(
                Icons.info_outline,
                'Tentang Sirkula',
                () => showAboutSirkulaSheet(context),
              ),
              _profileMenuRow(
                Icons.reviews_outlined,
                'Ulasan pengguna',
                () => _push(ReviewsPage(api: widget.api)),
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
              style: TextStyle(color: secondaryText, fontSize: 13),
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
  Widget _profileMenuRow(IconData icon, String title, VoidCallback? onTap) {
    const darkGreen = Color(0xFF204D38);

    return InkWell(
      onTap: onTap,
      child: SizedBox(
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
            const Icon(Icons.arrow_forward, color: darkGreen, size: 25),
          ],
        ),
      ),
    );
  }
}

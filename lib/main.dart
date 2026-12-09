import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'core/api_client.dart';
import 'core/layout/layout.dart';
import 'core/theme/sirkula_theme.dart';
import 'features/bartering/bartering_page.dart';
import 'features/discovery/discovery_page.dart';
import 'features/home/home_page.dart';
import 'features/marketplace/marketplace_page.dart';
import 'features/profile/profile_page.dart';
import 'features/transactions/cart_page.dart';
import 'features/transactions/notifications_page.dart';
import 'features/transactions/transactions_page.dart';
import 'features/wardrobe/wardrobe_page.dart';
import 'features/profile/welcome_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SirkulaApp());
}

class SirkulaApp extends StatefulWidget {
  /// [api] hanya diberikan oleh tes; aplikasi membuat ApiClient sendiri.
  const SirkulaApp({super.key, this.api});

  final ApiClient? api;

  @override
  State<SirkulaApp> createState() => _SirkulaAppState();
}

class _SirkulaAppState extends State<SirkulaApp> {
  late final ApiClient _api;
  late final bool _ownsApi;
  bool _sessionReady = false;

  @override
  void initState() {
    super.initState();
    _ownsApi = widget.api == null;
    _api = widget.api ?? ApiClient();

    _api.restoreSession().catchError((Object _) {}).whenComplete(() {
      if (mounted) {
        setState(() => _sessionReady = true);
      }
    });
  }

  @override
  void dispose() {
    if (_ownsApi) _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sirkula',
      debugShowCheckedModeBanner: false,
      theme: SirkulaTheme.light,
      home: !_sessionReady
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : AnimatedBuilder(
              animation: _api,
              builder: (context, child) {
                return _api.isAuthenticated
                    ? AppShell(api: _api)
                    : WelcomePage(api: _api);
              },
            ),
    );
  }
}

/// Kerangka utama aplikasi dengan navbar bawah sesuai Figma:
/// Home · Wardrobe · Barter · Thrift (halaman Transaksi) · Profile.
///
/// Modul tanpa tab (Marketplace, Discovery Map) dibuka dari Beranda sebagai
/// halaman baru dengan header dan tombol kembali.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.api});

  final ApiClient api;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selected = 0;

  // Label dan ikon mengikuti komponen "Navbar Fix" di Figma.
  static const _tabs = [
    SirkulaNavItem(label: 'Home', icon: LucideIcons.house),
    SirkulaNavItem(label: 'Wardrobe', icon: LucideIcons.shirt),
    SirkulaNavItem(label: 'Barter', icon: LucideIcons.gitCompareArrows),
    SirkulaNavItem(label: 'Thrift', icon: LucideIcons.shoppingBag),
    SirkulaNavItem(label: 'Profile', icon: LucideIcons.user),
  ];

  /// Membuka modul sebagai halaman baru berheader dengan tombol kembali.
  void _push(String title, Widget body) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SirkulaPage(
          header: SirkulaHeader(title: title),
          body: body,
        ),
      ),
    );
  }

  void _openFromHome(HomeDestination destination) {
    switch (destination) {
      // Marketplace punya header "Shop" dan tombol kembali sendiri.
      case HomeDestination.marketplace:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => MarketplacePage(api: widget.api)),
        );
      case HomeDestination.discovery:
        _push('Discovery Map', DiscoveryPage(api: widget.api));
      // Keranjang punya header sendiri (dengan tombol "Kelola").
      case HomeDestination.cart:
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => CartPage(api: widget.api)));
      case HomeDestination.wardrobe:
        setState(() => _selected = 1);
    }
  }

  void _select(int index) => setState(() => _selected = index);

  Widget _tab(int index) {
    final api = widget.api;
    return switch (index) {
      0 => HomePage(api: api, onNavigate: _openFromHome),
      1 => WardrobePage(api: api, onOpenProfile: () => _select(4)),
      2 => BarteringPage(api: api),
      3 => TransactionsPage(api: api),
      _ => ProfilePage(
        api: api,
        onOpenWardrobe: () => _select(1),
        onOpenBarter: () => _select(2),
        onOpenThrift: () => _select(3),
      ),
    };
  }

  /// Tab yang sudah punya judul sendiri tidak diberi header tambahan.
  static const _tabsWithOwnHeader = {0, 1, 4};

  @override
  Widget build(BuildContext context) {
    final page = _tab(_selected);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sirkulaStatusBarStyle,
      child: Scaffold(
        body: _tabsWithOwnHeader.contains(_selected)
            ? SafeArea(bottom: false, child: page)
            : SirkulaPage(
                header: SirkulaHeader(
                  title: _tabs[_selected].label,
                  showBack: false,
                  actions: [
                    if (_selected == 3)
                      IconButton(
                        tooltip: 'Notifikasi',
                        icon: const Icon(LucideIcons.bell),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => NotificationsPage(api: widget.api),
                          ),
                        ),
                      ),
                  ],
                ),
                body: page,
              ),
        bottomNavigationBar: SirkulaBottomNav(
          items: _tabs,
          currentIndex: _selected,
          onTap: _select,
        ),
      ),
    );
  }
}

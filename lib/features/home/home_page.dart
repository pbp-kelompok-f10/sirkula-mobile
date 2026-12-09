import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';
import 'package:sirkula_mobile/core/layout/layout.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_page.dart';
import 'package:sirkula_mobile/features/marketplace/product_detail_page.dart';

import 'widgets/area_sheet.dart';
import 'widgets/home_banner.dart';
import 'widgets/home_feed_tabs.dart';
import 'widgets/home_location_bar.dart';
import 'widgets/wardrobe_promo_card.dart';

/// Modul lain yang dibuka dari Beranda. AppShell yang menentukan caranya,
/// jadi Beranda tidak bergantung langsung pada halaman modul lain.
enum HomeDestination { marketplace, discovery, cart, wardrobe }

enum _Feed { forYou, all }

const _feedLabels = {
  _Feed.forYou: 'Untuk Kamu',
  _Feed.all: 'All Recommend Products',
};

/// Jumlah kartu di bagian Barter/Thrift Terdekat (2 baris × 2 kolom).
const _previewCount = 4;

/// Kategori memakai pencarian nama produk, karena produk belum punya
/// field kategori di backend.
const _categories = [
  (label: 'Laki-Laki', keyword: 'pria', icon: LucideIcons.user),
  (label: 'Perempuan', keyword: 'wanita', icon: LucideIcons.user),
  (label: 'Baju', keyword: 'baju', icon: LucideIcons.shirt),
  (label: 'Celana', keyword: 'celana', icon: LucideIcons.shirt),
  (label: 'Sepatu', keyword: 'sepatu', icon: LucideIcons.shoppingBag),
];

/// Beranda sesuai frame "Home" (yang atas) di Figma halaman Mobile.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.api, this.onNavigate});

  final ApiClient api;
  final ValueChanged<HomeDestination>? onNavigate;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _search = TextEditingController();
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _nearby = [];
  String _area = '';

  /// True setelah pengguna memilih area sendiri lewat tombol "Ubah".
  bool _areaChosen = false;
  bool _loading = true;
  Object? _error;
  _Feed _feed = _Feed.forYou;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (!_areaChosen && widget.api.isAuthenticated) {
        _area = await _profileArea();
      }
      final products = await _fetchProducts();
      final nearby = _area.isEmpty
          ? products
          : await _fetchProducts(location: _filterKeyword(_area));
      if (!mounted || request != _request) return;
      setState(() {
        _products = products;
        _nearby = nearby;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<String> _profileArea() async {
    try {
      final profile = await widget.api.get('accounts/profile/');
      return profile is Map ? (profile['location'] ?? '').toString() : '';
    } on ApiException {
      // Lokasi profil hanya pelengkap; Beranda tetap tampil tanpa lokasi.
      return '';
    }
  }

  Future<List<Map<String, dynamic>>> _fetchProducts({String? location}) async {
    final query = location == null || location.isEmpty
        ? ''
        : '?${Uri(queryParameters: {'location': location}).query}';
    final data = await widget.api.get('marketplace/products/$query');
    final items = data is List ? data : (data as Map)['results'] as List;
    return [for (final item in items) Map<String, dynamic>.from(item as Map)];
  }

  /// "Beji, Depok" → "Beji". Lokasi produk berupa teks bebas, jadi filter
  /// memakai bagian pertama alamat saja.
  String _filterKeyword(String area) => area.split(',').first.trim();

  bool _isBarter(Map<String, dynamic> product) =>
      product['listing_type']?.toString().toUpperCase() == 'BARTER';

  List<Map<String, dynamic>> get _nearbyBarter =>
      _nearby.where(_isBarter).toList();

  List<Map<String, dynamic>> get _nearbyThrift =>
      _nearby.where((p) => !_isBarter(p)).toList();

  /// "Untuk Kamu" mendahulukan produk di area pengguna, lalu sisanya.
  /// "All Recommend Products" menampilkan semua produk, terbaru dulu.
  List<Map<String, dynamic>> get _feedProducts {
    switch (_feed) {
      case _Feed.forYou:
        final nearbyIds = {for (final p in _nearby) p['id']};
        return [
          ..._nearby,
          ..._products.where((p) => !nearbyIds.contains(p['id'])),
        ];
      case _Feed.all:
        return [..._products]..sort(
          (a, b) => (b['created_at'] ?? '').toString().compareTo(
            (a['created_at'] ?? '').toString(),
          ),
        );
    }
  }

  void _openSearch(String query) {
    final keyword = query.trim();
    if (keyword.isEmpty) return;
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SirkulaPage(
          header: SirkulaHeader(title: 'Hasil "$keyword"'),
          body: MarketplacePage(api: widget.api, initialQuery: keyword),
        ),
      ),
    );
  }

  void _openProduct(Map<String, dynamic> product) {
    final id = int.tryParse('${product['id']}');
    if (id == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductDetailPage(api: widget.api, productId: id),
      ),
    );
  }

  void _openList(String title, List<Map<String, dynamic>> products) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SirkulaPage(
          header: SirkulaHeader(title: title),
          body: products.isEmpty
              ? const EmptyView(message: 'Belum ada produk.')
              : GridView.builder(
                  padding: const EdgeInsets.all(SirkulaSpacing.page),
                  gridDelegate: productGridDelegate,
                  itemCount: products.length,
                  itemBuilder: (_, index) =>
                      _productCard(products[index], mixed: true),
                ),
        ),
      ),
    );
  }

  Future<void> _changeArea() async {
    final chosen = await showAreaSheet(
      context,
      api: widget.api,
      current: _area,
    );
    if (chosen == null || chosen == _area) return;
    setState(() {
      _area = chosen;
      _areaChosen = true;
    });
    _load();
  }

  Widget _productCard(Map<String, dynamic> product, {bool mixed = false}) =>
      ProductCard(
        api: widget.api,
        product: product,
        reservePriceSpace: mixed,
        onTap: () => _openProduct(product),
      );

  Widget _preview(List<Map<String, dynamic>> products, String empty) {
    if (products.isEmpty) return EmptyView(message: empty, compact: true);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: productGridDelegate,
      itemCount: products.length.clamp(0, _previewCount),
      itemBuilder: (_, index) => _productCard(products[index]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SirkulaPage(
      header: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SirkulaSpacing.page,
            SirkulaSpacing.md,
            SirkulaSpacing.page,
            SirkulaSpacing.xs,
          ),
          child: SirkulaSearchBar(
            controller: _search,
            onSubmitted: _openSearch,
            hintText: 'Cari thrift atau barter...',
            actions: [
              SquareIconButton(
                icon: LucideIcons.send,
                tooltip: 'Discovery Map',
                onPressed: () =>
                    widget.onNavigate?.call(HomeDestination.discovery),
              ),
              SquareIconButton(
                icon: LucideIcons.shoppingCart,
                tooltip: 'Keranjang',
                onPressed: () => widget.onNavigate?.call(HomeDestination.cart),
              ),
            ],
          ),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading && _products.isEmpty) return const LoadingView();
    if (_error != null && _products.isEmpty) {
      return ErrorView(
        message: 'Beranda tidak dapat dimuat.\n$_error',
        onRetry: _load,
      );
    }
    final feed = _feedProducts;
    const gap = SizedBox(height: SirkulaSpacing.xl);
    const small = SizedBox(height: SirkulaSpacing.sm);
    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              SirkulaSpacing.page,
              0,
              SirkulaSpacing.page,
              0,
            ),
            sliver: SliverList.list(
              children: [
                HomeLocationBar(area: _area, onChange: _changeArea),
                const SizedBox(height: SirkulaSpacing.xs),
                HomeBanner(
                  onPressed: () =>
                      widget.onNavigate?.call(HomeDestination.marketplace),
                ),
                const SizedBox(height: SirkulaSpacing.lg),
                SectionHeader(
                  title: 'Belanja Sesuai Kategori',
                  onSeeAll: () => _openList('Semua produk', _products),
                ),
                const SizedBox(height: SirkulaSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final category in _categories)
                      Flexible(
                        child: CategoryButton(
                          label: category.label,
                          icon: category.icon,
                          onTap: () => _openSearch(category.keyword),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: SirkulaSpacing.lg),
                SectionHeader(
                  title: 'Barter Terdekat',
                  onSeeAll: () => _openList('Barter terdekat', _nearbyBarter),
                ),
                small,
                _preview(_nearbyBarter, 'Belum ada barang barter di area ini.'),
                const SizedBox(height: SirkulaSpacing.lg),
                SectionHeader(
                  title: 'Thrift Terdekat',
                  onSeeAll: () => _openList('Thrift terdekat', _nearbyThrift),
                ),
                small,
                _preview(_nearbyThrift, 'Belum ada barang thrift di area ini.'),
                gap,
                HomeFeedTabs<_Feed>(
                  options: _feedLabels,
                  selected: _feed,
                  onSelected: (feed) => setState(() => _feed = feed),
                ),
                const SizedBox(height: SirkulaSpacing.md),
                if (_feed == _Feed.forYou) ...[
                  WardrobePromoCard(
                    onOpen: () =>
                        widget.onNavigate?.call(HomeDestination.wardrobe),
                  ),
                  const SizedBox(height: SirkulaSpacing.lg),
                ],
              ],
            ),
          ),
          if (feed.isEmpty)
            const SliverToBoxAdapter(
              child: EmptyView(message: 'Belum ada produk untuk ditampilkan.'),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                SirkulaSpacing.page,
                0,
                SirkulaSpacing.page,
                SirkulaSpacing.xl,
              ),
              sliver: SliverGrid.builder(
                gridDelegate: productGridDelegate,
                itemCount: feed.length,
                itemBuilder: (_, index) =>
                    _productCard(feed[index], mixed: true),
              ),
            ),
        ],
      ),
    );
  }
}

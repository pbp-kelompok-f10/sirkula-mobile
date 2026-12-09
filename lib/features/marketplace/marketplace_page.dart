import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/discovery/discovery_page.dart';
import 'package:sirkula_mobile/features/transactions/cart_page.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_models.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_repository.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_widgets.dart';
import 'package:sirkula_mobile/features/marketplace/product_detail_page.dart';
import 'package:sirkula_mobile/features/marketplace/seller_products_page.dart';

class MarketplacePage extends StatefulWidget {
  const MarketplacePage({super.key, required this.api, this.initialQuery = ''});

  final ApiClient api;

  /// Kata kunci awal, misalnya dari kolom pencarian atau kategori di Beranda.
  final String initialQuery;

  @override
  State<MarketplacePage> createState() => _MarketplacePageState();
}

class _MarketplacePageState extends State<MarketplacePage> {
  late final MarketplaceRepository _repository;
  final _searchController = TextEditingController();
  MarketplaceFilter _filter = const MarketplaceFilter();
  List<MarketplaceProduct> _products = const [];
  bool _loading = true;
  Object? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _repository = MarketplaceRepository(widget.api);
    final query = widget.initialQuery.trim();
    _filter = MarketplaceFilter(query: query);
    _searchController.text = query;
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _repository.fetchCatalog(_filter);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _products = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  void _submitSearch() {
    FocusScope.of(context).unfocus();
    setState(() {
      _filter = _filter.copyWith(query: _searchController.text.trim());
    });
    _load();
  }

  void _toggleListingType(String type) {
    setState(() {
      if (_filter.listingType == type) {
        _filter = _filter.copyWith(clearListingType: true);
      } else {
        _filter = _filter.copyWith(listingType: type);
      }
    });
    _load();
  }

  void _cycleSort() {
    final nextSort = switch (_filter.sort) {
      'newest' => 'price_asc',
      'price_asc' => 'price_desc',
      _ => 'newest',
    };
    setState(() {
      _filter = _filter.copyWith(sort: nextSort);
    });
    _load();
  }

  String get _sortLabel => switch (_filter.sort) {
    'price_asc' => 'Termurah',
    'price_desc' => 'Termahal',
    _ => 'Terbaru',
  };

  Future<void> _openFilterSheet() async {
    final nextFilter = await showModalBottomSheet<MarketplaceFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => MarketplaceFilterSheet(
        initialFilter: _filter,
        onOpenMap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                appBar: AppBar(title: const Text('Discovery Map')),
                body: DiscoveryPage(api: widget.api),
              ),
            ),
          );
        },
      ),
    );
    if (nextFilter == null || !mounted) return;
    setState(() => _filter = nextFilter);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final extraFilters = _filter.activeFilterCount;
    return Scaffold(
      backgroundColor: MarketplacePalette.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (Navigator.of(context).canPop()) ...[
                            IconButton(
                              tooltip: 'Kembali',
                              onPressed: () => Navigator.of(context).maybePop(),
                              icon: const Icon(Icons.arrow_back),
                              color: MarketplacePalette.heading,
                            ),
                            const SizedBox(width: 4),
                          ],
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Shop',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: MarketplacePalette.heading,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Temukan barang baik di sekitarmu.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: MarketplacePalette.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Tooltip(
                            message: 'Produk Saya',
                            child: Material(
                              color: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(
                                  color: MarketplacePalette.border,
                                ),
                              ),
                              child: InkWell(
                                key: const Key('marketplace-seller-button'),
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => Navigator.of(context)
                                    .push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            SellerProductsPage(api: widget.api),
                                      ),
                                    )
                                    .then((_) => _load()),
                                child: const SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Icon(
                                    Icons.inventory_2_outlined,
                                    color: MarketplacePalette.primary,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Tooltip(
                            message: 'Buka keranjang',
                            child: Material(
                              color: MarketplacePalette.softMint,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                key: const Key('marketplace-cart-button'),
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => CartPage(api: widget.api),
                                  ),
                                ),
                                child: const SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Icon(
                                    Icons.add_shopping_cart_rounded,
                                    color: MarketplacePalette.primary,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _submitSearch(),
                        decoration: InputDecoration(
                          hintText: 'Cari baju, thrift atau barter...',
                          hintStyle: const TextStyle(
                            color: MarketplacePalette.muted,
                            fontSize: 14,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: MarketplacePalette.heading,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    _submitSearch();
                                  },
                                )
                              : IconButton(
                                  icon: const Icon(
                                    Icons.arrow_forward,
                                    size: 18,
                                    color: MarketplacePalette.primary,
                                  ),
                                  tooltip: 'Cari produk',
                                  onPressed: _submitSearch,
                                ),
                          filled: true,
                          fillColor: MarketplacePalette.searchFill,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: MarketplacePalette.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _ShopFilterButton(
                              key: const Key('marketplace-filter-button'),
                              label: extraFilters > 0
                                  ? 'Filter ($extraFilters)'
                                  : 'Filter',
                              background: MarketplacePalette.lime,
                              foreground: MarketplacePalette.primary,
                              onTap: _openFilterSheet,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ShopFilterButton(
                              label: 'Barter',
                              background: _filter.listingType == 'BARTER'
                                  ? MarketplacePalette.primary
                                  : Colors.white,
                              foreground: _filter.listingType == 'BARTER'
                                  ? Colors.white
                                  : MarketplacePalette.primary,
                              borderColor: _filter.listingType == 'BARTER'
                                  ? MarketplacePalette.primary
                                  : MarketplacePalette.border,
                              onTap: () => _toggleListingType('BARTER'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ShopFilterButton(
                              label: 'Thrift',
                              background: _filter.listingType == 'THRIFT'
                                  ? MarketplacePalette.primary
                                  : Colors.white,
                              foreground: _filter.listingType == 'THRIFT'
                                  ? Colors.white
                                  : MarketplacePalette.primary,
                              borderColor: _filter.listingType == 'THRIFT'
                                  ? MarketplacePalette.primary
                                  : MarketplacePalette.border,
                              onTap: () => _toggleListingType('THRIFT'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ShopFilterButton(
                              key: const Key('marketplace-sort-button'),
                              label: _sortLabel,
                              background: Colors.transparent,
                              foreground: MarketplacePalette.primary,
                              onTap: _cycleSort,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Pilihan di dekatmu',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: MarketplacePalette.heading,
                              ),
                            ),
                          ),
                          Text(
                            '${_products.length} barang',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: MarketplacePalette.muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (_loading)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Produk tidak dapat dimuat: $_error',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton.tonal(
                            onPressed: _load,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (_products.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      'Tidak ada produk yang ditemukan.',
                      style: TextStyle(color: MarketplacePalette.muted),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverLayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.crossAxisExtent;
                      final columns = width >= 900
                          ? 4
                          : width >= 600
                          ? 3
                          : 2;
                      return SliverGrid(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final product = _products[index];
                          return MarketplaceProductCard(
                            api: widget.api,
                            product: product,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ProductDetailPage(
                                  api: widget.api,
                                  productId: product.id,
                                ),
                              ),
                            ),
                          );
                        }, childCount: _products.length),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.65,
                        ),
                      );
                    },
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: MarketplacePalette.bannerBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Barang lama, kesempatan baru. Yuk, mulai barter!',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: MarketplacePalette.heading,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopFilterButton extends StatelessWidget {
  const _ShopFilterButton({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.borderColor,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: borderColor == null
            ? BorderSide.none
            : BorderSide(color: borderColor!, width: 1.6),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 42,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

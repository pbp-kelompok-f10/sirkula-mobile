import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';
import 'package:sirkula_mobile/features/marketplace/product_detail_page.dart';

import 'checkout_page.dart';
import 'data/transactions_repository.dart';
import 'widgets/cart_item_tile.dart';
import 'widgets/cart_summary_bar.dart';
import 'widgets/segment_tabs.dart';
import 'widgets/seller_group.dart';

enum _CartTab { all, thrift, barter }

const _tabLabels = {
  _CartTab.all: 'Semua',
  _CartTab.thrift: 'Beli Thrift',
  _CartTab.barter: 'Ajuan Barter',
};

/// Halaman Keranjang sesuai frame "Cart" di Figma halaman Mobile.
///
/// Barang thrift berasal dari keranjang (`transactions/cart/`), sedangkan
/// barang barter adalah ajuan barter yang masih menunggu
/// (`bartering/offers/`). Hanya barang thrift yang ikut checkout.
class CartPage extends StatefulWidget {
  const CartPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  late final _repository = TransactionsRepository(widget.api);
  List<CartEntry> _entries = [];
  final _selected = <String>{};
  _CartTab _tab = _CartTab.all;
  bool _managing = false;
  bool _loading = true;
  bool _busy = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (widget.api.isAuthenticated) {
      _load(selectThrift: true);
    } else {
      _loading = false;
    }
  }

  Future<void> _load({bool selectThrift = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await _repository.fetchCart();
      if (!mounted) return;
      setState(() {
        _entries = entries;
        final keys = {for (final entry in entries) entry.key};
        _selected.retainAll(keys);
        // Saat pertama dibuka, semua barang thrift langsung dipilih.
        if (selectThrift) {
          _selected.addAll([
            for (final entry in entries)
              if (!entry.isBarter) entry.key,
          ]);
        }
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  List<CartEntry> get _visible => switch (_tab) {
    _CartTab.all => _entries,
    _CartTab.thrift => _entries.where((e) => !e.isBarter).toList(),
    _CartTab.barter => _entries.where((e) => e.isBarter).toList(),
  };

  List<CartEntry> get _selectedThrift => [
    for (final entry in _entries)
      if (!entry.isBarter && _selected.contains(entry.key)) entry,
  ];

  List<CartEntry> get _selectedVisible => [
    for (final entry in _visible)
      if (_selected.contains(entry.key)) entry,
  ];

  void _toggle(CartEntry entry, bool value) {
    setState(() {
      value ? _selected.add(entry.key) : _selected.remove(entry.key);
    });
  }

  void _toggleAll(bool value) {
    setState(() {
      final keys = _visible.map((entry) => entry.key);
      value ? _selected.addAll(keys) : _selected.removeAll(keys);
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _remove(List<CartEntry> entries) async {
    if (entries.isEmpty) return;
    final barter = entries.where((e) => e.isBarter).length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          entries.length == 1
              ? 'Hapus barang ini?'
              : 'Hapus ${entries.length} barang?',
        ),
        content: Text(
          barter > 0
              ? 'Ajuan barter yang dihapus akan dibatalkan.'
              : 'Barang akan dikeluarkan dari keranjang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: SirkulaColors.error),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    var failed = 0;
    for (final entry in entries) {
      try {
        await _repository.remove(entry);
      } on ApiException {
        failed++;
      }
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (failed == 0) _managing = false;
    });
    if (failed > 0) _showMessage('$failed barang gagal dihapus.');
    await _load();
  }

  Future<void> _checkout() async {
    final selected = _selectedThrift;
    if (selected.isEmpty) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CheckoutPage(
          repository: _repository,
          selected: selected,
          cart: _entries,
        ),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  void _openProduct(CartEntry entry) {
    final id = int.tryParse('${entry.product['id']}');
    if (id == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductDetailPage(api: widget.api, productId: id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authenticated = widget.api.isAuthenticated;
    return Scaffold(
      backgroundColor: SirkulaColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              count: _entries.length,
              managing: _managing,
              onManage: authenticated && _entries.isNotEmpty
                  ? () => setState(() => _managing = !_managing)
                  : null,
            ),
            Expanded(child: _buildBody(authenticated)),
          ],
        ),
      ),
      bottomNavigationBar: authenticated && _entries.isNotEmpty
          ? _buildSummary()
          : null,
    );
  }

  Widget _buildBody(bool authenticated) {
    if (!authenticated) {
      return const EmptyView(
        icon: Icons.lock_outline,
        message: 'Masuk dulu lewat tab Profile untuk melihat keranjang.',
      );
    }
    if (_loading && _entries.isEmpty) return const LoadingView();
    if (_error != null && _entries.isEmpty) {
      return ErrorView(
        message: 'Keranjang tidak dapat dimuat.\n$_error',
        onRetry: _load,
      );
    }
    final visible = _visible;
    final selectedVisible = _selectedVisible.length;
    final groups = <dynamic, List<CartEntry>>{};
    for (final entry in visible) {
      groups.putIfAbsent(entry.sellerId, () => []).add(entry);
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          SirkulaSpacing.page,
          0,
          SirkulaSpacing.page,
          SirkulaSpacing.xl,
        ),
        children: [
          SegmentTabs<_CartTab>(
            options: _tabLabels,
            selected: _tab,
            onSelected: (tab) => setState(() => _tab = tab),
          ),
          const SizedBox(height: SirkulaSpacing.sm),
          if (visible.isNotEmpty)
            Row(
              children: [
                SirkulaCheckbox(
                  value: selectedVisible == visible.length,
                  onChanged: _busy ? null : _toggleAll,
                  label: 'Pilih semua',
                ),
                const Spacer(),
                Text(
                  '$selectedVisible dari ${visible.length} dipilih',
                  style: const TextStyle(
                    fontSize: 11,
                    color: SirkulaColors.textMuted,
                  ),
                ),
              ],
            ),
          const SizedBox(height: SirkulaSpacing.sm),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 80),
              child: EmptyView(
                icon: LucideIcons.shoppingCart,
                message: switch (_tab) {
                  _CartTab.barter => 'Belum ada ajuan barter.',
                  _ => 'Keranjangmu masih kosong.\nYuk, cari barang di Shop!',
                },
              ),
            ),
          for (final group in groups.values) ...[
            SellerGroup(
              seller: _sellerName(group.first.product),
              onChat: () => _showMessage('Fitur chat belum tersedia.'),
              children: [
                for (final entry in group)
                  CartItemTile(
                    api: widget.api,
                    entry: entry,
                    selected: _selected.contains(entry.key),
                    onSelected: (value) => _toggle(entry, value),
                    onRemove: () => _remove([entry]),
                    onTap: () => _openProduct(entry),
                  ),
              ],
            ),
            const SizedBox(height: SirkulaSpacing.md),
          ],
          if (_tab != _CartTab.thrift && visible.any((entry) => entry.isBarter))
            Container(
              padding: const EdgeInsets.all(SirkulaSpacing.md),
              decoration: BoxDecoration(
                color: SirkulaColors.mint,
                borderRadius: BorderRadius.circular(SirkulaRadius.md),
              ),
              child: const Text(
                'Ajuan barter diproses terpisah dari pembelian thrift.',
                style: TextStyle(fontSize: 12, color: SirkulaColors.primary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    if (_managing) {
      final selected = _selectedVisible;
      return CartSummaryBar(
        title: 'Barang dipilih',
        amount: '${selected.length} barang',
        note: 'Ajuan barter yang dihapus akan dibatalkan.',
        actionLabel: 'Hapus (${selected.length})',
        destructive: true,
        loading: _busy,
        onAction: selected.isEmpty ? null : () => _remove(selected),
      );
    }
    final selected = _selectedThrift;
    final total = selected.fold<num>(0, (sum, entry) => sum + entry.price);
    return CartSummaryBar(
      title: 'Total Tagihan',
      amount: formatRupiah(total),
      note: '${selected.length} barang thrift dipilih • belum termasuk ongkir',
      actionLabel: 'Checkout (${selected.length})',
      loading: _busy,
      onAction: selected.isEmpty ? null : _checkout,
    );
  }
}

/// Backend belum mengirim nama penjual, jadi dipakai id-nya bila perlu.
String _sellerName(Map<String, dynamic> product) {
  final name = product['seller_name'] ?? product['seller_username'];
  if (name != null && '$name'.isNotEmpty) return '$name';
  return 'Penjual #${product['seller'] ?? '-'}';
}

/// "← Keranjang (6)            Kelola" beserta subjudulnya.
class _Header extends StatelessWidget {
  const _Header({
    required this.count,
    required this.managing,
    required this.onManage,
  });

  final int count;
  final bool managing;
  final VoidCallback? onManage;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SirkulaSpacing.sm,
        SirkulaSpacing.sm,
        SirkulaSpacing.page,
        SirkulaSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (canPop)
                IconButton(
                  tooltip: 'Kembali',
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(
                    LucideIcons.arrowLeft,
                    color: SirkulaColors.primary,
                  ),
                )
              else
                const SizedBox(width: SirkulaSpacing.sm),
              Expanded(
                child: Text(
                  count > 0 ? 'Keranjang ($count)' : 'Keranjang',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: SirkulaColors.primary,
                  ),
                ),
              ),
              if (onManage != null)
                TextButton(
                  onPressed: onManage,
                  style: TextButton.styleFrom(
                    foregroundColor: SirkulaColors.primary,
                    textStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(managing ? 'Selesai' : 'Kelola'),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: SirkulaSpacing.sm),
            child: const Text(
              'Barang pilihanmu, selangkah lebih dekat.',
              style: TextStyle(fontSize: 12, color: SirkulaColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_models.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_repository.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_widgets.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key, this.api});

  final ApiClient? api;

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  MarketplaceRepository? _repository;
  List<MarketplaceProduct> _thriftItems = const [];
  List<BarterOfferSummary> _barterOffers = const [];
  final Set<int> _selectedIds = <int>{};
  String _tab = 'all';
  bool _loading = true;
  bool _managing = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (widget.api != null) {
      _repository = MarketplaceRepository(widget.api!);
    }
    _load();
  }

  Future<void> _load() async {
    final repo = _repository;
    final api = widget.api;
    if (repo == null || api == null || !api.isAuthenticated) {
      setState(() {
        _thriftItems = const [];
        _barterOffers = const [];
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final cart = await repo.fetchCart();
      List<BarterOfferSummary> offers = const [];
      try {
        offers = await repo.fetchOutgoingBarterOffers();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _thriftItems = cart.items;
        _barterOffers = offers;
        _selectedIds
          ..clear()
          ..addAll(cart.items.map((e) => e.id));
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

  Future<void> _removeItem(int productId) async {
    final repo = _repository;
    if (repo == null) return;
    try {
      await repo.removeFromCart(productId);
      if (!mounted) return;
      setState(() {
        _thriftItems = _thriftItems.where((e) => e.id != productId).toList();
        _selectedIds.remove(productId);
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _clearCart() async {
    final repo = _repository;
    if (repo == null || _thriftItems.isEmpty) return;
    try {
      await repo.clearCart();
      if (!mounted) return;
      setState(() {
        _thriftItems = const [];
        _selectedIds.clear();
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _openCheckoutDialog() async {
    final repo = _repository;
    if (repo == null || _selectedIds.isEmpty) return;
    final addressController = TextEditingController();
    final phoneController = TextEditingController();
    var purchaseMethod = 'delivery';
    var shippingMethod = 'regular';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Checkout Thrift'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: addressController,
                  decoration: const InputDecoration(
                    labelText: 'Alamat pengiriman',
                    hintText: 'Jl. Margonda Raya No. 10, Depok',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor HP',
                    hintText: '081234567890',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: purchaseMethod,
                  decoration: const InputDecoration(
                    labelText: 'Metode pembelian',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'delivery', child: Text('Kirim')),
                    DropdownMenuItem(
                      value: 'pickup',
                      child: Text('Ambil sendiri'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => purchaseMethod = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: shippingMethod,
                  decoration: const InputDecoration(labelText: 'Pengiriman'),
                  items: const [
                    DropdownMenuItem(value: 'regular', child: Text('Reguler')),
                    DropdownMenuItem(value: 'express', child: Text('Ekspres')),
                    DropdownMenuItem(value: 'pickup', child: Text('Pickup')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => shippingMethod = value);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: MarketplacePalette.primary,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Buat Pesanan'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) {
      addressController.dispose();
      phoneController.dispose();
      return;
    }
    try {
      await repo.checkout(
        address: addressController.text,
        phoneNumber: phoneController.text,
        purchaseMethod: purchaseMethod,
        shippingMethod: shippingMethod,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pesanan berhasil dibuat!')));
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      addressController.dispose();
      phoneController.dispose();
    }
  }

  double get _selectedTotal {
    var total = 0.0;
    for (final item in _thriftItems) {
      if (_selectedIds.contains(item.id)) {
        total += item.price;
      }
    }
    return total;
  }

  int get _totalCount => _thriftItems.length + _barterOffers.length;

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = widget.api?.isAuthenticated ?? false;
    final showThrift = _tab == 'all' || _tab == 'thrift';
    final showBarter = _tab == 'all' || _tab == 'barter';

    final groupedThrift = <String, List<MarketplaceProduct>>{};
    for (final item in _thriftItems) {
      groupedThrift.putIfAbsent(item.sellerUsername, () => []).add(item);
    }

    return Scaffold(
      backgroundColor: MarketplacePalette.background,
      appBar: AppBar(
        backgroundColor: MarketplacePalette.background,
        foregroundColor: MarketplacePalette.heading,
        elevation: 0,
        title: Text(
          'Keranjang ($_totalCount)',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (_thriftItems.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => _managing = !_managing),
              child: Text(
                _managing ? 'Selesai' : 'Kelola',
                style: const TextStyle(
                  color: MarketplacePalette.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Barang pilihanmu, selangkah lebih dekat.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: MarketplacePalette.muted,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _CartTabPill(
                      label: 'Semua',
                      selected: _tab == 'all',
                      onTap: () => setState(() => _tab = 'all'),
                    ),
                    const SizedBox(width: 8),
                    _CartTabPill(
                      label: 'Beli Thrift',
                      selected: _tab == 'thrift',
                      onTap: () => setState(() => _tab = 'thrift'),
                    ),
                    const SizedBox(width: 8),
                    _CartTabPill(
                      label: 'Ajuan Barter',
                      selected: _tab == 'barter',
                      onTap: () => setState(() => _tab = 'barter'),
                    ),
                  ],
                ),
                if (_thriftItems.isNotEmpty && showThrift) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Checkbox(
                        value: _selectedIds.length == _thriftItems.length,
                        activeColor: MarketplacePalette.primary,
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              _selectedIds.addAll(
                                _thriftItems.map((e) => e.id),
                              );
                            } else {
                              _selectedIds.clear();
                            }
                          });
                        },
                      ),
                      const Text(
                        'Pilih semua',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: MarketplacePalette.heading,
                        ),
                      ),
                      const Spacer(),
                      if (_managing)
                        TextButton(
                          onPressed: _clearCart,
                          child: Text(
                            'Kosongkan',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        )
                      else
                        Text(
                          '${_selectedIds.length} dari $_totalCount dipilih',
                          style: const TextStyle(
                            fontSize: 12,
                            color: MarketplacePalette.muted,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : !isAuthenticated
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Login diperlukan untuk melihat keranjang dan ajuan barter.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: MarketplacePalette.muted),
                      ),
                    ),
                  )
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Keranjang gagal dimuat: $_error'),
                        const SizedBox(height: 12),
                        FilledButton.tonal(
                          onPressed: _load,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  )
                : (_thriftItems.isEmpty && _barterOffers.isEmpty)
                ? const Center(
                    child: Text(
                      'Keranjangmu masih kosong.',
                      style: TextStyle(
                        fontSize: 14,
                        color: MarketplacePalette.muted,
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      children: [
                        if (showThrift)
                          for (final entry in groupedThrift.entries)
                            _buildSellerGroupCard(entry.key, entry.value),
                        if (showBarter && _barterOffers.isNotEmpty)
                          for (final offer in _barterOffers)
                            _buildBarterOfferCard(offer),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: MarketplacePalette.bannerBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Ajuan barter diproses terpisah dari pembelian thrift.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: MarketplacePalette.heading,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          if (_thriftItems.isNotEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: MarketplacePalette.border),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Total Tagihan',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: MarketplacePalette.muted,
                                ),
                              ),
                              Text(
                                formatMarketplaceRupiah(_selectedTotal),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: MarketplacePalette.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: MarketplacePalette.primary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _selectedIds.isEmpty
                              ? null
                              : _openCheckoutDialog,
                          child: Text(
                            'Checkout (${_selectedIds.length})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${_selectedIds.length} barang thrift dipilih • belum termasuk ongkir',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: MarketplacePalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSellerGroupCard(
    String sellerName,
    List<MarketplaceProduct> items,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MarketplacePalette.border),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(
                  Icons.checkroom_outlined,
                  size: 18,
                  color: MarketplacePalette.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    sellerName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: MarketplacePalette.heading,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _selectedIds.contains(item.id),
                      activeColor: MarketplacePalette.primary,
                      onChanged: (checked) {
                        setState(() {
                          if (checked == true) {
                            _selectedIds.add(item.id);
                          } else {
                            _selectedIds.remove(item.id);
                          }
                        });
                      },
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 72,
                        height: 72,
                        child: MarketplaceProductImage(
                          api: widget.api!,
                          imagePath: item.image,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'THRIFT',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: MarketplacePalette.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: MarketplacePalette.heading,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formatMarketplaceRupiah(item.price),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: MarketplacePalette.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          InkWell(
                            onTap: () => _removeItem(item.id),
                            child: const Text(
                              'Hapus',
                              style: TextStyle(
                                fontSize: 12,
                                color: MarketplacePalette.primary,
                                decoration: TextDecoration.underline,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarterOfferCard(BarterOfferSummary offer) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MarketplacePalette.border),
        ),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 68,
                height: 68,
                child: MarketplaceProductImage(
                  api: widget.api!,
                  imagePath: offer.requestedProductImage,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'BARTER • ${offer.status}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: MarketplacePalette.primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    offer.requestedProductName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: MarketplacePalette.heading,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tukar Dengan: ${offer.offeredProductName}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: MarketplacePalette.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartTabPill extends StatelessWidget {
  const _CartTabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? MarketplacePalette.primary : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
        side: BorderSide(
          color: selected
              ? MarketplacePalette.primary
              : MarketplacePalette.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : MarketplacePalette.primary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/transactions/cart_page.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_models.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_repository.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_widgets.dart';
import 'package:sirkula_mobile/features/marketplace/seller_products_page.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({
    super.key,
    required this.api,
    required this.productId,
  });

  final ApiClient api;
  final int productId;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late final MarketplaceRepository _repository;
  MarketplaceProduct? _product;
  List<MarketplaceProduct> _relatedBarter = const [];
  List<MarketplaceProduct> _relatedThrift = const [];
  String _activeImage = '';
  bool _loading = true;
  bool _submittingCart = false;
  bool _isOwnProduct = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _repository = MarketplaceRepository(widget.api);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final product = await _repository.fetchProductDetail(widget.productId);
      final username = await widget.api.currentUsername();
      List<MarketplaceProduct> relatedBarter = const [];
      List<MarketplaceProduct> relatedThrift = const [];
      try {
        final results = await Future.wait([
          _repository.fetchCatalog(
            const MarketplaceFilter(listingType: 'BARTER'),
          ),
          _repository.fetchCatalog(
            const MarketplaceFilter(listingType: 'THRIFT'),
          ),
        ]);
        relatedBarter = results[0]
            .where((item) => item.id != product.id)
            .take(4)
            .toList();
        relatedThrift = results[1]
            .where((item) => item.id != product.id)
            .take(4)
            .toList();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _product = product;
        _isOwnProduct =
            username != null &&
            product.sellerUsername.isNotEmpty &&
            username == product.sellerUsername;
        _activeImage = product.image.isNotEmpty
            ? product.image
            : (product.gallery.isNotEmpty ? product.gallery.first.image : '');
        _relatedBarter = relatedBarter;
        _relatedThrift = relatedThrift;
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

  Future<void> _addToCart(MarketplaceProduct product) async {
    if (!widget.api.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Silakan login terlebih dahulu untuk memasukkan ke keranjang.',
          ),
        ),
      );
      return;
    }
    setState(() => _submittingCart = true);
    try {
      await _repository.addToCart(product.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.name} dimasukkan ke keranjang.'),
          action: SnackBarAction(label: 'Lihat', onPressed: _openCart),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _submittingCart = false);
    }
  }

  void _openCart() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => CartPage(api: widget.api)));
  }

  Future<void> _openBarterOfferDialog(MarketplaceProduct product) async {
    if (!widget.api.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Login diperlukan untuk mengajukan barter.'),
        ),
      );
      return;
    }
    List<MarketplaceProduct> myBarterProducts;
    try {
      final mine = await _repository.fetchMyProducts();
      myBarterProducts = mine
          .where(
            (item) =>
                item.isBarter && item.isAvailable && item.id != product.id,
          )
          .toList();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
      return;
    }
    if (!mounted) return;
    if (myBarterProducts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tambahkan produk bertipe Barter terlebih dahulu di Produk Saya.',
          ),
        ),
      );
      return;
    }
    final offer = await showDialog<_BarterOfferChoice>(
      context: context,
      builder: (_) => _BarterOfferDialog(
        product: product,
        myBarterProducts: myBarterProducts,
      ),
    );
    if (offer == null || !mounted) return;
    try {
      await _repository.createBarterOffer(
        requestedProductId: product.id,
        offeredProductId: offer.offeredId,
        message: offer.message,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tawaran barter berhasil dikirim!')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    return Scaffold(
      backgroundColor: MarketplacePalette.background,
      appBar: AppBar(
        backgroundColor: MarketplacePalette.background,
        foregroundColor: MarketplacePalette.heading,
        title: const Text('Detail Produk'),
        actions: [
          IconButton(
            tooltip: 'Keranjang',
            onPressed: _openCart,
            icon: const Icon(Icons.shopping_cart_outlined),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Detail produk tidak dapat dimuat: $_error',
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
            )
          : product == null
          ? const Center(child: Text('Produk tidak ditemukan.'))
          : _buildContent(product),
    );
  }

  Widget _buildContent(MarketplaceProduct product) {
    final allImages = <String>[
      if (product.image.isNotEmpty) product.image,
      for (final item in product.gallery)
        if (item.image.isNotEmpty && item.image != product.image) item.image,
    ];
    final sellerInitial = product.sellerUsername.isNotEmpty
        ? product.sellerUsername[0].toUpperCase()
        : 'S';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: 1,
            child: MarketplaceProductImage(
              api: widget.api,
              imagePath: _activeImage,
            ),
          ),
        ),
        if (allImages.length > 1) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: allImages.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final imagePath = allImages[index];
                final selected = imagePath == _activeImage;
                return GestureDetector(
                  onTap: () => setState(() => _activeImage = imagePath),
                  child: Container(
                    width: 76,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? MarketplacePalette.primary
                            : MarketplacePalette.border,
                        width: selected ? 2.2 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: MarketplaceProductImage(
                      api: widget.api,
                      imagePath: imagePath,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: product.isBarter
                  ? Colors.transparent
                  : MarketplacePalette.primary,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: MarketplacePalette.primary),
            ),
            child: Text(
              product.listingTypeLabel,
              style: TextStyle(
                color: product.isBarter
                    ? MarketplacePalette.primary
                    : Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          product.name,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: MarketplacePalette.primary,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        if (!product.isBarter)
          Text(
            formatMarketplaceRupiah(product.price),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: MarketplacePalette.heading,
            ),
          ),
        if (product.description.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            product.description,
            style: const TextStyle(
              fontSize: 14,
              color: MarketplacePalette.heading,
              height: 1.5,
            ),
          ),
        ],
        if (product.brand.isNotEmpty ||
            product.size.isNotEmpty ||
            product.usageDuration.isNotEmpty ||
            (product.isBarter && product.barterReason.isNotEmpty)) ...[
          const SizedBox(height: 20),
          const Text(
            'Spesifikasi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: MarketplacePalette.heading,
            ),
          ),
          const SizedBox(height: 8),
          if (product.brand.isNotEmpty)
            _SpecRow(label: 'Brand', value: product.brand),
          if (product.size.isNotEmpty)
            _SpecRow(label: 'Ukuran', value: product.size),
          if (product.isBarter && product.barterReason.isNotEmpty)
            _SpecRow(label: 'Alasan Barter', value: product.barterReason),
          if (product.usageDuration.isNotEmpty)
            _SpecRow(label: 'Durasi Pemakaian', value: product.usageDuration),
        ],
        if (product.location.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text(
            'Lokasi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: MarketplacePalette.heading,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 18,
                color: MarketplacePalette.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  product.location,
                  style: const TextStyle(
                    fontSize: 14,
                    color: MarketplacePalette.heading,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (product.isBarter && product.barterWantedList.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text(
            'Barang Barter yang Diterima',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: MarketplacePalette.heading,
            ),
          ),
          const SizedBox(height: 6),
          for (final wanted in product.barterWantedList)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  '),
                  Expanded(child: Text(wanted)),
                ],
              ),
            ),
        ],
        const SizedBox(height: 22),
        if (_isOwnProduct)
          _OwnProductNotice(
            onManage: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SellerProductsPage(api: widget.api),
              ),
            ),
          )
        else
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: MarketplacePalette.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: product.isBarter
                        ? () => _openBarterOfferDialog(product)
                        : _openCart,
                    icon: Icon(
                      product.isBarter
                          ? Icons.swap_horiz_rounded
                          : Icons.shopping_bag_outlined,
                      size: 18,
                    ),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        product.isBarter
                            ? 'Hubungi Pemilik'
                            : 'Lihat Keranjang',
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: MarketplacePalette.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      side: BorderSide(
                        color: (!product.isBarter && product.isAvailable)
                            ? MarketplacePalette.primary
                            : MarketplacePalette.border,
                        width: 1.6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed:
                        (!product.isBarter &&
                            product.isAvailable &&
                            !_submittingCart)
                        ? () => _addToCart(product)
                        : null,
                    icon: const Icon(
                      Icons.add_shopping_cart_outlined,
                      size: 18,
                    ),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _submittingCart ? 'Menyimpan...' : '+ Keranjang',
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        const Divider(height: 36),
        Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: MarketplacePalette.lime,
              child: Text(
                sellerInitial,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: MarketplacePalette.primary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.sellerUsername,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: MarketplacePalette.heading,
                    ),
                  ),
                  const Text(
                    'Penjual',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: MarketplacePalette.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_relatedBarter.isNotEmpty) ...[
          const Divider(height: 36),
          _buildRelatedSection('Explore Barter Lain', _relatedBarter),
        ],
        if (_relatedThrift.isNotEmpty) ...[
          const SizedBox(height: 24),
          _buildRelatedSection('Explore Thrift', _relatedThrift),
        ],
      ],
    );
  }

  Widget _buildRelatedSection(String title, List<MarketplaceProduct> products) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: MarketplacePalette.primary,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.66,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final item = products[index];
            return MarketplaceProductCard(
              api: widget.api,
              product: item,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      ProductDetailPage(api: widget.api, productId: item.id),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: MarketplacePalette.heading,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: MarketplacePalette.heading),
            ),
          ),
        ],
      ),
    );
  }
}

typedef _BarterOfferChoice = ({int offeredId, String message});

/// Dialog pengajuan barter. Controller pesan dimiliki State agar baru
/// di-dispose setelah animasi tutup dialog selesai.
class _BarterOfferDialog extends StatefulWidget {
  const _BarterOfferDialog({
    required this.product,
    required this.myBarterProducts,
  });

  final MarketplaceProduct product;
  final List<MarketplaceProduct> myBarterProducts;

  @override
  State<_BarterOfferDialog> createState() => _BarterOfferDialogState();
}

class _BarterOfferDialogState extends State<_BarterOfferDialog> {
  final _message = TextEditingController();
  late int _selectedOfferedId = widget.myBarterProducts.first.id;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ajukan Barter'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tukar dengan: ${widget.product.name}'),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _selectedOfferedId,
              decoration: const InputDecoration(
                labelText: 'Pilih barang milikmu',
              ),
              items: widget.myBarterProducts
                  .map(
                    (item) => DropdownMenuItem<int>(
                      value: item.id,
                      child: Text(item.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedOfferedId = value);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _message,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Pesan untuk pemilik (opsional)',
                hintText: 'Tulis kondisi atau lokasi COD...',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: MarketplacePalette.primary,
          ),
          onPressed: () => Navigator.pop<_BarterOfferChoice>(context, (
            offeredId: _selectedOfferedId,
            message: _message.text,
          )),
          child: const Text('Kirim Tawaran'),
        ),
      ],
    );
  }
}

class _OwnProductNotice extends StatelessWidget {
  const _OwnProductNotice({required this.onManage});

  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MarketplacePalette.softMint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Ini produkmu, jadi tidak bisa dibeli atau dibarter sendiri.',
            style: TextStyle(color: MarketplacePalette.heading),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onManage,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Kelola di Produk Saya'),
          ),
        ],
      ),
    );
  }
}

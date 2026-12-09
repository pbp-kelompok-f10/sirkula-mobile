import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_models.dart';

class MarketplaceProductImage extends StatelessWidget {
  const MarketplaceProductImage({
    super.key,
    required this.api,
    required this.imagePath,
    this.fit = BoxFit.cover,
  });

  final ApiClient api;
  final String imagePath;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      color: MarketplacePalette.softMint,
      child: const Center(
        child: Icon(
          Icons.checkroom_outlined,
          size: 38,
          color: MarketplacePalette.primary,
        ),
      ),
    );
    if (imagePath.trim().isEmpty) return placeholder;
    final url = Uri.parse(api.baseUrl).resolve(imagePath).toString();
    return Image.network(url, fit: fit, errorBuilder: (_, _, _) => placeholder);
  }
}

class MarketplaceProductCard extends StatelessWidget {
  const MarketplaceProductCard({
    super.key,
    required this.api,
    required this.product,
    required this.onTap,
  });

  final ApiClient api;
  final MarketplaceProduct product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: MarketplacePalette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: MarketplaceProductImage(
                  api: api,
                  imagePath: product.image,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 10, 11, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: MarketplacePalette.softMint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      product.listingTypeLabel,
                      style: const TextStyle(
                        color: MarketplacePalette.primary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: MarketplacePalette.heading,
                      height: 1.25,
                    ),
                  ),
                  if (!product.isBarter) ...[
                    const SizedBox(height: 4),
                    Text(
                      formatMarketplaceRupiah(product.price),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: MarketplacePalette.primary,
                      ),
                    ),
                  ],
                  if (product.location.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      product.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: MarketplacePalette.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MarketplaceFilterSheet extends StatefulWidget {
  const MarketplaceFilterSheet({
    super.key,
    required this.initialFilter,
    required this.onOpenMap,
  });

  final MarketplaceFilter initialFilter;
  final VoidCallback onOpenMap;

  @override
  State<MarketplaceFilterSheet> createState() => _MarketplaceFilterSheetState();
}

class _MarketplaceFilterSheetState extends State<MarketplaceFilterSheet> {
  late final TextEditingController _minPrice;
  late final TextEditingController _maxPrice;
  late final TextEditingController _size;
  late final TextEditingController _location;
  late String? _listingType;
  late String _sort;

  @override
  void initState() {
    super.initState();
    _minPrice = TextEditingController(text: widget.initialFilter.minPrice);
    _maxPrice = TextEditingController(text: widget.initialFilter.maxPrice);
    _size = TextEditingController(text: widget.initialFilter.size);
    _location = TextEditingController(text: widget.initialFilter.location);
    _listingType = widget.initialFilter.listingType;
    _sort = widget.initialFilter.sort;
  }

  @override
  void dispose() {
    _minPrice.dispose();
    _maxPrice.dispose();
    _size.dispose();
    _location.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _minPrice.clear();
      _maxPrice.clear();
      _size.clear();
      _location.clear();
      _listingType = null;
      _sort = 'newest';
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          10,
          20,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: MarketplacePalette.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Filter Produk',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: MarketplacePalette.heading,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _reset,
                  child: const Text(
                    'Reset',
                    style: TextStyle(
                      color: MarketplacePalette.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Jenis Listing',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: MarketplacePalette.heading,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _FilterOptionChip(
                    label: 'Semua',
                    selected: _listingType == null,
                    onTap: () => setState(() => _listingType = null),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _FilterOptionChip(
                    label: 'Thrift',
                    selected: _listingType == 'THRIFT',
                    onTap: () => setState(() => _listingType = 'THRIFT'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _FilterOptionChip(
                    label: 'Barter',
                    selected: _listingType == 'BARTER',
                    onTap: () => setState(() => _listingType = 'BARTER'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Harga (Rp)',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: MarketplacePalette.heading,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minPrice,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Minimum',
                      hintText: '0',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _maxPrice,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Maksimum',
                      hintText: '500000',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Ukuran',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: MarketplacePalette.heading,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in const [
                  'XS',
                  'S',
                  'M',
                  'L',
                  'XL',
                  'All Size',
                ])
                  ChoiceChip(
                    label: Text(preset),
                    selected: _size.text.toUpperCase() == preset.toUpperCase(),
                    onSelected: (selected) {
                      setState(() {
                        _size.text = selected ? preset : '';
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _size,
              decoration: const InputDecoration(
                labelText: 'Atau tulis ukuran',
                hintText: 'Contoh: M, 42, Oversize',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Lokasi',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: MarketplacePalette.heading,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onOpenMap();
                  },
                  icon: const Icon(Icons.map_outlined, size: 16),
                  label: const Text('Buka peta lengkap'),
                  style: TextButton.styleFrom(
                    foregroundColor: MarketplacePalette.primary,
                  ),
                ),
              ],
            ),
            TextField(
              controller: _location,
              decoration: const InputDecoration(
                labelText: 'Kota atau area',
                hintText: 'Contoh: Depok, Menteng',
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Urutkan',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: MarketplacePalette.heading,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _sort,
              items: const [
                DropdownMenuItem(value: 'newest', child: Text('Terbaru')),
                DropdownMenuItem(
                  value: 'price_asc',
                  child: Text('Harga terendah'),
                ),
                DropdownMenuItem(
                  value: 'price_desc',
                  child: Text('Harga tertinggi'),
                ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _sort = value);
              },
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: MarketplacePalette.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(
                    context,
                    widget.initialFilter.copyWith(
                      listingType: _listingType,
                      clearListingType: _listingType == null,
                      minPrice: _minPrice.text.trim(),
                      maxPrice: _maxPrice.text.trim(),
                      size: _size.text.trim(),
                      location: _location.text.trim(),
                      sort: _sort,
                    ),
                  );
                },
                child: const Text(
                  'Terapkan Filter',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterOptionChip extends StatelessWidget {
  const _FilterOptionChip({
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
        side: const BorderSide(color: MarketplacePalette.primary, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : MarketplacePalette.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

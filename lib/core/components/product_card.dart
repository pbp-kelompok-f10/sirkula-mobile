import 'package:flutter/material.dart';

import '../api_client.dart';
import '../theme/sirkula_colors.dart';
import '../theme/sirkula_theme.dart';
import 'sirkula_tag.dart';

/// Grid 2 kolom yang dipakai untuk semua daftar produk.
const productGridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
  crossAxisCount: 2,
  crossAxisSpacing: SirkulaSpacing.md,
  mainAxisSpacing: SirkulaSpacing.md,
  childAspectRatio: .7,
);

/// Kartu produk ala Figma: foto di atas, lalu label jenis (Barter/Thrift),
/// nama, harga (khusus thrift), dan lokasi di bawah.
/// Data memakai bentuk JSON dari `GET /api/v1/marketplace/products/`.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.api,
    required this.product,
    this.onTap,
    this.reservePriceSpace = false,
  });

  final ApiClient api;
  final Map<String, dynamic> product;
  final VoidCallback? onTap;

  /// Sisakan ruang baris harga pada kartu barter, supaya foto tetap sejajar
  /// bila kartu barter dan thrift berdampingan dalam satu grid.
  final bool reservePriceSpace;

  bool get isBarter =>
      product['listing_type']?.toString().toUpperCase() == 'BARTER';

  @override
  Widget build(BuildContext context) {
    final location = (product['location'] ?? '').toString();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ProductPhoto(api: api, image: product['image']),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SirkulaTag(isBarter ? 'Barter' : 'Thrift'),
                  const SizedBox(height: 6),
                  Text(
                    '${product['name'] ?? ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: SirkulaColors.text,
                    ),
                  ),
                  // Barang barter tidak punya harga, cukup label di atas.
                  if (!isBarter || reservePriceSpace) ...[
                    const SizedBox(height: 4),
                    Visibility(
                      visible: !isBarter,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: Text(
                        isBarter ? '' : formatRupiah(product['price']),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: SirkulaColors.primary,
                        ),
                      ),
                    ),
                  ],
                  if (location.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: SirkulaColors.textMuted,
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

/// Foto produk dari backend, dengan placeholder bila kosong atau gagal dimuat.
class ProductPhoto extends StatelessWidget {
  const ProductPhoto({
    super.key,
    required this.api,
    required this.image,
    this.fit = BoxFit.cover,
  });

  final ApiClient api;
  final dynamic image;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final value = image?.toString() ?? '';
    const placeholder = ColoredBox(
      color: SirkulaColors.photoPlaceholder,
      child: Center(
        child: Icon(
          Icons.checkroom_outlined,
          size: 40,
          color: SirkulaColors.textMuted,
        ),
      ),
    );
    if (value.isEmpty) return placeholder;
    return ColoredBox(
      color: SirkulaColors.photoPlaceholder,
      child: Image.network(
        Uri.parse(api.baseUrl).resolve(value).toString(),
        width: double.infinity,
        height: double.infinity,
        fit: fit,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}

/// 150000 → "Rp 150.000".
String formatRupiah(dynamic value) {
  final number = double.tryParse(value?.toString() ?? '');
  if (number == null) return 'Harga tidak dicantumkan';
  final digits = number.round().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'Rp $digits';
}

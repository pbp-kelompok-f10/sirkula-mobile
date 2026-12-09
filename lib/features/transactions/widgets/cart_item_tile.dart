import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';

import '../data/transactions_repository.dart';

/// Satu barang di Keranjang: checkbox, foto, jenis, nama, lalu harga
/// (thrift) atau barang tukarannya (barter), dan tautan "Hapus".
class CartItemTile extends StatelessWidget {
  const CartItemTile({
    super.key,
    required this.api,
    required this.entry,
    required this.selected,
    required this.onSelected,
    required this.onRemove,
    this.onTap,
  });

  final ApiClient api;
  final CartEntry entry;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final VoidCallback onRemove;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final product = entry.product;
    final name = '${product['name'] ?? ''}';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: SirkulaSpacing.sm),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 32,
              child: Checkbox(
                value: selected,
                onChanged: (value) => onSelected(value ?? false),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                activeColor: SirkulaColors.navbar,
                side: const BorderSide(color: SirkulaColors.border, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                semanticLabel: 'Pilih $name',
              ),
            ),
            const SizedBox(width: SirkulaSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(SirkulaRadius.sm),
              child: SizedBox.square(
                dimension: 80,
                child: ProductPhoto(api: api, image: product['image']),
              ),
            ),
            const SizedBox(width: SirkulaSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.isBarter ? 'BARTER' : 'THRIFT',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .4,
                      color: SirkulaColors.primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: SirkulaColors.primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (entry.isBarter)
                    Text(
                      'Tukar Dengan: ${entry.offeredProduct?['name'] ?? '-'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: SirkulaColors.textMuted,
                      ),
                    )
                  else
                    Text(
                      formatRupiah(product['price']),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: SirkulaColors.primary,
                      ),
                    ),
                  const SizedBox(height: 2),
                  InkWell(
                    onTap: onRemove,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        'Hapus',
                        semanticsLabel: 'Hapus $name',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: SirkulaColors.primary,
                          decoration: TextDecoration.underline,
                          decorationColor: SirkulaColors.primary,
                        ),
                      ),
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

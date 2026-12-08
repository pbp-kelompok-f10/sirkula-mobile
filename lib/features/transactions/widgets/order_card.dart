import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/components/components.dart';

import '../data/transactions_repository.dart';
import 'status_pill.dart';

/// Ringkasan satu pesanan di Riwayat Transaksi: nomor, tanggal, status,
/// barang pertama, dan total.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.repository,
    required this.order,
    required this.onTap,
  });

  final TransactionsRepository repository;
  final Map<String, dynamic> order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final items = order['items'] is List ? order['items'] as List : const [];
    final first = items.isEmpty ? null : items.first as Map;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(SirkulaSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${order['order_number'] ?? 'Pesanan'}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: SirkulaColors.primary,
                          ),
                        ),
                        Text(
                          formatDate(order['created_at']),
                          style: const TextStyle(
                            fontSize: 11,
                            color: SirkulaColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusPill(status: order['status']),
                ],
              ),
              const Divider(height: SirkulaSpacing.xl),
              if (first != null)
                FutureBuilder<Map<String, dynamic>>(
                  future: repository.product(first['product']),
                  builder: (context, snapshot) {
                    final product = snapshot.data ?? const {};
                    return Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(SirkulaRadius.sm),
                          child: SizedBox.square(
                            dimension: 56,
                            child: ProductPhoto(
                              api: repository.api,
                              image: product['image'],
                            ),
                          ),
                        ),
                        const SizedBox(width: SirkulaSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${product['name'] ?? 'Memuat...'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (items.length > 1)
                                Text(
                                  '+${items.length - 1} barang lainnya',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: SirkulaColors.textMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              const SizedBox(height: SirkulaSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      paymentStatusLabel(order['payment_status']),
                      style: const TextStyle(
                        fontSize: 11,
                        color: SirkulaColors.textMuted,
                      ),
                    ),
                  ),
                  const Text(
                    'Total ',
                    style: TextStyle(
                      fontSize: 12,
                      color: SirkulaColors.textMuted,
                    ),
                  ),
                  Text(
                    formatRupiah(order['total']),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: SirkulaColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

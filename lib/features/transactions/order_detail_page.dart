import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';
import 'package:sirkula_mobile/core/layout/layout.dart';

import 'data/transactions_repository.dart';
import 'payment_page.dart';
import 'widgets/status_pill.dart';
import 'widgets/summary_row.dart';

const _actionLabels = {
  'CONFIRMED': 'Konfirmasi',
  'SHIPPED': 'Tandai dikirim',
  'COMPLETED': 'Tandai selesai',
  'CANCELLED': 'Batalkan',
};

/// Detail satu pesanan: barang, pengiriman, pembayaran, dan riwayat status.
///
/// Penjual ([asSeller]) bisa mengubah status; pembeli bisa menyelesaikan
/// pembayaran pesanan lama yang belum lunas.
class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({
    super.key,
    required this.repository,
    required this.orderId,
    this.asSeller = false,
  });

  final TransactionsRepository repository;
  final dynamic orderId;
  final bool asSeller;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  Map<String, dynamic>? _order;
  Object? _error;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final order = await widget.repository.fetchOrder(widget.orderId);
      if (mounted) setState(() => _order = order);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _update(String status) async {
    if (status == 'CANCELLED') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Batalkan pesanan?'),
          content: const Text('Pembeli akan diberi tahu pembatalan ini.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Kembali'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: SirkulaColors.error),
              child: const Text('Batalkan'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() => _updating = true);
    try {
      final order = await widget.repository.updateStatus(
        widget.orderId,
        status,
      );
      if (mounted) setState(() => _order = order);
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  void _openPayment(Map<String, dynamic> order) {
    Navigator.of(context)
        .push(
          MaterialPageRoute<bool>(
            builder: (_) =>
                PaymentPage(repository: widget.repository, order: order),
          ),
        )
        .then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    return SirkulaPage(
      header: const SirkulaHeader(title: 'Detail Pesanan'),
      bottom: order == null ? null : _actions(order),
      body: order == null
          ? _error == null
                ? const LoadingView()
                : ErrorView(
                    message: 'Pesanan tidak dapat dimuat.\n$_error',
                    onRetry: _load,
                  )
          : RefreshIndicator(onRefresh: _load, child: _content(order)),
    );
  }

  Widget? _actions(Map<String, dynamic> order) {
    if (widget.asSeller) {
      final next = orderTransitions['${order['status']}'] ?? const [];
      if (next.isEmpty) return null;
      return Row(
        children: [
          for (var i = 0; i < next.length; i++) ...[
            if (i > 0) const SizedBox(width: SirkulaSpacing.sm),
            Expanded(
              child: next[i] == 'CANCELLED'
                  ? SirkulaButton.secondary(
                      label: _actionLabels[next[i]]!,
                      loading: _updating,
                      onPressed: () => _update(next[i]),
                    )
                  : SirkulaButton(
                      label: _actionLabels[next[i]]!,
                      loading: _updating,
                      onPressed: () => _update(next[i]),
                    ),
            ),
          ],
        ],
      );
    }
    if (order['payment_status'] == 'PENDING' &&
        order['status'] != 'CANCELLED') {
      return SirkulaButton(
        label: 'Selesaikan pembayaran',
        onPressed: () => _openPayment(order),
      );
    }
    return null;
  }

  Widget _content(Map<String, dynamic> order) {
    final items = order['items'] is List ? order['items'] as List : const [];
    final history = order['status_history'] is List
        ? order['status_history'] as List
        : const [];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        SirkulaSpacing.page,
        SirkulaSpacing.sm,
        SirkulaSpacing.page,
        SirkulaSpacing.xl,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${order['order_number'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: SirkulaColors.primary,
                    ),
                  ),
                  Text(
                    'Dibuat ${formatDate(order['created_at'])}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: SirkulaColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            StatusPill(status: order['status']),
          ],
        ),
        const SizedBox(height: SirkulaSpacing.lg),
        _Card(
          title: 'Barang',
          children: [
            for (final item in items)
              FutureBuilder<Map<String, dynamic>>(
                future: widget.repository.product((item as Map)['product']),
                builder: (context, snapshot) {
                  final product = snapshot.data ?? const {};
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(SirkulaRadius.sm),
                          child: SizedBox.square(
                            dimension: 48,
                            child: ProductPhoto(
                              api: widget.repository.api,
                              image: product['image'],
                            ),
                          ),
                        ),
                        const SizedBox(width: SirkulaSpacing.md),
                        Expanded(
                          child: Text(
                            '${product['name'] ?? 'Memuat...'}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          formatRupiah(item['price']),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
        _Card(
          title: 'Pengiriman',
          children: [
            _Info(label: 'Alamat', value: order['address']),
            _Info(label: 'Nomor HP', value: order['phone_number']),
            _Info(
              label: 'Metode',
              value:
                  purchaseMethodLabels[order['purchase_method']] ??
                  order['purchase_method'],
            ),
            _Info(
              label: 'Kurir',
              value:
                  shippingMethodLabels[order['shipping_method']] ??
                  order['shipping_method'],
            ),
          ],
        ),
        _Card(
          title: 'Pembayaran',
          children: [
            SummaryRow(
              label: 'Status',
              value: paymentStatusLabel(order['payment_status']),
            ),
            SummaryRow(
              label: 'Subtotal',
              value: formatRupiah(order['subtotal']),
            ),
            SummaryRow(
              label: 'Ongkir',
              value: formatRupiah(order['shipping_cost']),
            ),
            SummaryRow(
              label: 'Biaya admin',
              value: formatRupiah(order['admin_fee']),
            ),
            const Divider(height: SirkulaSpacing.xl),
            SummaryRow(
              label: 'Total',
              value: formatRupiah(order['total']),
              emphasize: true,
            ),
          ],
        ),
        if (history.isNotEmpty)
          _Card(
            title: 'Riwayat status',
            children: [
              for (var i = history.length - 1; i >= 0; i--)
                _TimelineRow(
                  entry: history[i] as Map,
                  current: i == history.length - 1,
                ),
            ],
          ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: SirkulaSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(SirkulaSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: SirkulaColors.primary,
              ),
            ),
            const SizedBox(height: SirkulaSpacing.sm),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});

  final String label;
  final dynamic value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: SirkulaColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              '${value ?? '-'}',
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.entry, required this.current});

  final Map entry;
  final bool current;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Icon(
              Icons.circle,
              size: 10,
              color: current ? SirkulaColors.accent : SirkulaColors.disabled,
            ),
          ),
          const SizedBox(width: SirkulaSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  orderStatusLabel(entry['status']),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: current ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
                if ('${entry['note'] ?? ''}'.isNotEmpty)
                  Text(
                    '${entry['note']}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: SirkulaColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            formatDate(entry['created_at']),
            style: const TextStyle(
              fontSize: 11,
              color: SirkulaColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

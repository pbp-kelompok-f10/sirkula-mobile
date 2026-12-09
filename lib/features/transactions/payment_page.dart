import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';
import 'package:sirkula_mobile/core/layout/layout.dart';

import 'data/transactions_repository.dart';
import 'order_detail_page.dart';

/// Konfirmasi pembayaran pesanan.
///
/// Sirkula tidak memakai payment gateway: backend melunasi pesanan saat
/// checkout. Pesanan lama yang masih menunggu dilunasi otomatis sekali lewat
/// endpoint `payment-status` ketika halaman ini dibuka.
class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key, required this.repository, required this.order});

  final TransactionsRepository repository;
  final Map<String, dynamic> order;

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  late Map<String, dynamic> _order = widget.order;
  bool _confirming = false;
  String? _error;

  bool get _paid => _order['payment_status'] == 'PAID';
  bool get _failed => _order['payment_status'] == 'FAILED';

  @override
  void initState() {
    super.initState();
    if (!_paid && !_failed) _confirm();
  }

  Future<void> _confirm() async {
    setState(() {
      _confirming = true;
      _error = null;
    });
    try {
      final order = await widget.repository.checkPayment(_order['id']);
      if (mounted) setState(() => _order = order);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  void _openOrder() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<bool>(
        builder: (_) => OrderDetailPage(
          repository: widget.repository,
          orderId: _order['id'],
        ),
      ),
      result: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _paid
        ? 'Pembayaran berhasil!'
        : _failed
        ? 'Pembayaran gagal'
        : _confirming
        ? 'Memproses pembayaran…'
        : 'Pembayaran belum selesai';
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(true);
      },
      child: SirkulaPage(
        header: SirkulaHeader(
          title: 'Pembayaran',
          onBack: () => Navigator.of(context).pop(true),
        ),
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_error != null && !_confirming) ...[
              SirkulaButton(
                label: 'Coba lagi',
                icon: LucideIcons.refreshCw,
                onPressed: _confirm,
              ),
              const SizedBox(height: SirkulaSpacing.sm),
            ],
            SirkulaButton.secondary(
              label: 'Lihat detail pesanan',
              onPressed: _openOrder,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(SirkulaSpacing.page),
          children: [
            const SizedBox(height: SirkulaSpacing.xl),
            Center(
              child: _confirming
                  ? const SizedBox(
                      width: 96,
                      height: 96,
                      child: CircularProgressIndicator(),
                    )
                  : Icon(
                      _paid ? LucideIcons.circleCheck : LucideIcons.circleX,
                      size: 120,
                      color: _paid
                          ? SirkulaColors.accent
                          : SirkulaColors.disabled,
                    ),
            ),
            const SizedBox(height: SirkulaSpacing.xl),
            Center(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: SirkulaColors.primary,
                ),
              ),
            ),
            const SizedBox(height: SirkulaSpacing.xs),
            Center(
              child: Text(
                '${_order['order_number'] ?? ''}',
                style: const TextStyle(color: SirkulaColors.textMuted),
              ),
            ),
            if (_error case final error?) ...[
              const SizedBox(height: SirkulaSpacing.md),
              Center(
                child: Text(
                  error,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
            const SizedBox(height: SirkulaSpacing.xl),
            Center(
              child: Text(
                'Total ${formatRupiah(_order['total'])}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: SirkulaColors.primary,
                ),
              ),
            ),
            const SizedBox(height: SirkulaSpacing.sm),
            Center(
              child: Text(
                'Status: ${paymentStatusLabel(_order['payment_status'])}',
                style: const TextStyle(color: SirkulaColors.textMuted),
              ),
            ),
            if (_paid) ...[
              const SizedBox(height: SirkulaSpacing.md),
              const Center(
                child: Text(
                  'Pesanan diteruskan ke penjual untuk dikonfirmasi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: SirkulaColors.textMuted),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

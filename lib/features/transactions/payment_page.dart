import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';
import 'package:sirkula_mobile/core/layout/layout.dart';

import 'data/transactions_repository.dart';
import 'order_detail_page.dart';

/// Kode QRIS untuk membayar pesanan yang baru dibuat.
class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key, required this.repository, required this.order});

  final TransactionsRepository repository;
  final Map<String, dynamic> order;

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  late Map<String, dynamic> _order = widget.order;
  bool _checking = false;

  bool get _paid => _order['payment_status'] == 'PAID';
  bool get _failed => _order['payment_status'] == 'FAILED';

  Future<void> _check() async {
    setState(() => _checking = true);
    try {
      final order = await widget.repository.checkPayment(_order['id']);
      if (!mounted) return;
      setState(() => _order = order);
      if (!_paid && !_failed) {
        _message('Pembayaran belum diterima. Coba lagi sebentar lagi.');
      } else {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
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
    final qr = '${_order['payment_qr_url'] ?? ''}';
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
            if (!_paid && !_failed) ...[
              SirkulaButton(
                label: 'Cek status pembayaran',
                icon: LucideIcons.refreshCw,
                loading: _checking,
                onPressed: _check,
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
            Center(
              child: Text(
                _paid
                    ? 'Pembayaran berhasil!'
                    : _failed
                    ? 'Pembayaran gagal atau kedaluwarsa'
                    : 'Scan QRIS untuk membayar',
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
            const SizedBox(height: SirkulaSpacing.xl),
            Center(
              child: Container(
                width: 260,
                height: 260,
                padding: const EdgeInsets.all(SirkulaSpacing.md),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(SirkulaRadius.lg),
                  border: Border.all(color: const Color(0xffe4e4dc)),
                ),
                child: _paid
                    ? const Icon(
                        LucideIcons.circleCheck,
                        size: 120,
                        color: SirkulaColors.accent,
                      )
                    : qr.isEmpty || _failed
                    ? const Icon(
                        LucideIcons.qrCode,
                        size: 120,
                        color: SirkulaColors.disabled,
                      )
                    : Image.network(
                        qr,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Center(
                          child: Text(
                            'Kode QR tidak dapat dimuat.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
              ),
            ),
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
          ],
        ),
      ),
    );
  }
}

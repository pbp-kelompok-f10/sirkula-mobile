import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';
import 'package:sirkula_mobile/core/layout/layout.dart';

import 'data/transactions_repository.dart';
import 'payment_page.dart';
import 'widgets/segment_tabs.dart';
import 'widgets/summary_row.dart';

/// Formulir checkout barang thrift yang dipilih di Keranjang.
///
/// Belum ada frame checkout di Figma, jadi gayanya mengikuti Keranjang.
/// Setelah berhasil, halaman diganti dengan [PaymentPage]. Pembayaran langsung
/// lunas karena Sirkula tidak memakai payment gateway.
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({
    super.key,
    required this.repository,
    required this.selected,
    required this.cart,
  });

  final TransactionsRepository repository;
  final List<CartEntry> selected;

  /// Seluruh isi keranjang, untuk mengembalikan barang yang tidak dipilih.
  final List<CartEntry> cart;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _address = TextEditingController();
  final _phone = TextEditingController();
  String _purchase = 'COD';
  String _shipping = 'REGULAR';
  String? _addressError;
  String? _phoneError;
  bool _submitting = false;

  @override
  void dispose() {
    _address.dispose();
    _phone.dispose();
    super.dispose();
  }

  num get _subtotal =>
      widget.selected.fold<num>(0, (sum, entry) => sum + entry.price);

  num get _shippingCost => shippingCosts[_shipping] ?? 0;

  num get _total => _subtotal + _shippingCost + adminFee;

  bool _validate() {
    final address = _address.text.trim();
    final phone = _phone.text.replaceAll(RegExp(r'[\s-]'), '');
    setState(() {
      _addressError = address.length < 10
          ? 'Tulis alamat lengkap (minimal 10 karakter).'
          : null;
      _phoneError = RegExp(r'^\+?\d{9,15}$').hasMatch(phone)
          ? null
          : 'Nomor HP harus 9–15 digit angka.';
    });
    return _addressError == null && _phoneError == null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_validate()) return;
    setState(() => _submitting = true);
    try {
      final order = await widget.repository.checkout(
        selected: widget.selected,
        cart: widget.cart,
        form: CheckoutForm(
          address: _address.text.trim(),
          phoneNumber: _phone.text.replaceAll(RegExp(r'[\s-]'), ''),
          purchaseMethod: _purchase,
          shippingMethod: _shipping,
        ),
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<bool>(
          builder: (_) =>
              PaymentPage(repository: widget.repository, order: order),
        ),
        result: true,
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Checkout gagal: ${error.message}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = widget.repository.api;
    return SirkulaPage(
      header: const SirkulaHeader(title: 'Checkout'),
      bottom: SirkulaButton(
        label: 'Bayar ${formatRupiah(_total)}',
        icon: LucideIcons.wallet,
        loading: _submitting,
        onPressed: _submit,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          SirkulaSpacing.page,
          SirkulaSpacing.sm,
          SirkulaSpacing.page,
          SirkulaSpacing.xl,
        ),
        children: [
          _Section(
            title: 'Barang (${widget.selected.length})',
            child: Column(
              children: [
                for (final entry in widget.selected)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(SirkulaRadius.sm),
                          child: SizedBox.square(
                            dimension: 48,
                            child: ProductPhoto(
                              api: api,
                              image: entry.product['image'],
                            ),
                          ),
                        ),
                        const SizedBox(width: SirkulaSpacing.md),
                        Expanded(
                          child: Text(
                            '${entry.product['name'] ?? ''}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: SirkulaColors.primary,
                            ),
                          ),
                        ),
                        Text(
                          formatRupiah(entry.product['price']),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          _Section(
            title: 'Data pengiriman',
            child: Column(
              children: [
                SirkulaTextField(
                  controller: _address,
                  label: 'Alamat lengkap',
                  hintText: 'Jalan, nomor rumah, kecamatan, kota',
                  prefixIcon: LucideIcons.mapPin,
                  errorText: _addressError,
                  onChanged: (_) {
                    if (_addressError != null) {
                      setState(() => _addressError = null);
                    }
                  },
                  maxLines: 2,
                  enabled: !_submitting,
                ),
                const SizedBox(height: SirkulaSpacing.md),
                SirkulaTextField(
                  controller: _phone,
                  label: 'Nomor HP',
                  hintText: '08xxxxxxxxxx',
                  prefixIcon: LucideIcons.phone,
                  errorText: _phoneError,
                  onChanged: (_) {
                    if (_phoneError != null) setState(() => _phoneError = null);
                  },
                  keyboardType: TextInputType.phone,
                  enabled: !_submitting,
                ),
              ],
            ),
          ),
          _Section(
            title: 'Metode pembelian',
            child: SegmentTabs<String>(
              options: purchaseMethodLabels,
              selected: _purchase,
              onSelected: (value) => setState(() => _purchase = value),
            ),
          ),
          _Section(
            title: 'Pengiriman',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentTabs<String>(
                  options: shippingMethodLabels,
                  selected: _shipping,
                  onSelected: (value) => setState(() => _shipping = value),
                ),
                const SizedBox(height: SirkulaSpacing.sm),
                Text(
                  _shippingCost == 0
                      ? 'Ongkir gratis'
                      : 'Ongkir ${formatRupiah(_shippingCost)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: SirkulaColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          _Section(
            title: 'Ringkasan pembayaran',
            child: Column(
              children: [
                SummaryRow(label: 'Subtotal', value: formatRupiah(_subtotal)),
                SummaryRow(label: 'Ongkir', value: formatRupiah(_shippingCost)),
                SummaryRow(label: 'Biaya admin', value: formatRupiah(adminFee)),
                const Divider(height: SirkulaSpacing.xl),
                SummaryRow(
                  label: 'Total',
                  value: formatRupiah(_total),
                  emphasize: true,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(SirkulaSpacing.md),
            decoration: BoxDecoration(
              color: SirkulaColors.mint,
              borderRadius: BorderRadius.circular(SirkulaRadius.md),
            ),
            child: const Text(
              'Pembayaran langsung diproses setelah pesanan dibuat.',
              style: TextStyle(fontSize: 12, color: SirkulaColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: SirkulaSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: SirkulaColors.primary,
            ),
          ),
          const SizedBox(height: SirkulaSpacing.sm),
          child,
        ],
      ),
    );
  }
}

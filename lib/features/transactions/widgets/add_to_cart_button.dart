import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';

import '../cart_page.dart';
import '../data/transactions_repository.dart';

/// Tombol "Tambah ke Keranjang" untuk halaman detail produk.
///
/// Hanya tampil untuk barang thrift yang masih tersedia; barang barter
/// diajukan lewat modul Barter.
class AddToCartButton extends StatefulWidget {
  const AddToCartButton({super.key, required this.api, required this.product});

  final ApiClient api;
  final Map<String, dynamic> product;

  @override
  State<AddToCartButton> createState() => _AddToCartButtonState();
}

class _AddToCartButtonState extends State<AddToCartButton> {
  bool _adding = false;

  bool get _available =>
      widget.product['listing_type']?.toString().toUpperCase() != 'BARTER' &&
      widget.product['is_available'] != false;

  Future<void> _add() async {
    final messenger = ScaffoldMessenger.of(context);
    if (!widget.api.isAuthenticated) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Masuk dulu untuk memakai keranjang.')),
      );
      return;
    }
    setState(() => _adding = true);
    try {
      await TransactionsRepository(widget.api).addToCart(widget.product['id']);
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Barang masuk ke keranjang.'),
            // Snackbar bertombol tidak hilang sendiri kecuali diatur begini.
            persist: false,
            action: SnackBarAction(
              label: 'Lihat',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => CartPage(api: widget.api)),
              ),
            ),
          ),
        );
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_available) return const SizedBox.shrink();
    // Column dengan ukuran minimum supaya tombol tidak memenuhi layar saat
    // dipakai sebagai `bottomNavigationBar`.
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(SirkulaSpacing.page),
            child: SirkulaButton(
              label: 'Tambah ke Keranjang',
              icon: LucideIcons.shoppingCart,
              loading: _adding,
              onPressed: _add,
            ),
          ),
        ],
      ),
    );
  }
}

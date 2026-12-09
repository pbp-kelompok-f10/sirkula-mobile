import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';

import 'cart_page.dart';
import 'data/transactions_repository.dart';
import 'order_detail_page.dart';
import 'widgets/order_card.dart';
import 'widgets/segment_tabs.dart';

enum _Role { buyer, seller }

const _roleLabels = {_Role.buyer: 'Pembelian', _Role.seller: 'Penjualan'};

const _statusFilters = {
  '': 'Semua',
  'PENDING': 'Menunggu',
  'CONFIRMED': 'Dikonfirmasi',
  'SHIPPED': 'Dikirim',
  'COMPLETED': 'Selesai',
  'CANCELLED': 'Dibatalkan',
};

/// Tab "Thrift": pintasan ke Keranjang dan riwayat pesanan thrift, baik
/// sebagai pembeli maupun penjual.
class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  late TransactionsRepository _repository = TransactionsRepository(widget.api);
  List<Map<String, dynamic>> _orders = [];
  _Role _role = _Role.buyer;
  String _status = '';
  bool _loading = false;
  Object? _error;
  late bool _authenticated;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _authenticated = widget.api.isAuthenticated;
    widget.api.addListener(_onApiChanged);
    if (_authenticated) _load();
  }

  @override
  void didUpdateWidget(covariant TransactionsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api) {
      oldWidget.api.removeListener(_onApiChanged);
      widget.api.addListener(_onApiChanged);
      _repository = TransactionsRepository(widget.api);
      _onApiChanged(force: true);
    }
  }

  @override
  void dispose() {
    widget.api.removeListener(_onApiChanged);
    super.dispose();
  }

  void _onApiChanged({bool force = false}) {
    final authenticated = widget.api.isAuthenticated;
    if (!force && authenticated == _authenticated) return;
    setState(() {
      _request++;
      _authenticated = authenticated;
      _orders = [];
      _error = null;
      _loading = false;
    });
    if (authenticated) _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final orders = await _repository.fetchOrders(role: _role.name);
      if (!mounted || request != _request) return;
      setState(() {
        _orders = orders;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  void _selectRole(_Role role) {
    if (role == _role) return;
    setState(() {
      _role = role;
      _orders = [];
    });
    _load();
  }

  Future<void> _openCart() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => CartPage(api: widget.api)));
    if (mounted && _authenticated) _load();
  }

  Future<void> _openOrder(Map<String, dynamic> order) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderDetailPage(
          repository: _repository,
          orderId: order['id'],
          asSeller: _role == _Role.seller,
        ),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (!_authenticated) {
      return const EmptyView(
        icon: Icons.lock_outline,
        message: 'Masuk dulu lewat tab Profile untuk melihat transaksimu.',
      );
    }
    final orders = _status.isEmpty
        ? _orders
        : _orders.where((order) => order['status'] == _status).toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          SirkulaSpacing.page,
          SirkulaSpacing.sm,
          SirkulaSpacing.page,
          SirkulaSpacing.xl,
        ),
        children: [
          _CartShortcut(onTap: _openCart),
          const SizedBox(height: SirkulaSpacing.lg),
          const Text(
            'Riwayat Transaksi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: SirkulaColors.primary,
            ),
          ),
          const SizedBox(height: SirkulaSpacing.sm),
          SegmentTabs<_Role>(
            options: _roleLabels,
            selected: _role,
            onSelected: _selectRole,
          ),
          const SizedBox(height: SirkulaSpacing.sm),
          FilterChips<String>(
            options: _statusFilters,
            selected: _status,
            onSelected: (status) => setState(() => _status = status),
          ),
          const SizedBox(height: SirkulaSpacing.md),
          if (_loading && _orders.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 80),
              child: LoadingView(),
            )
          else if (_error != null && _orders.isEmpty)
            ErrorView(
              message: 'Transaksi tidak dapat dimuat.\n$_error',
              onRetry: _load,
            )
          else if (orders.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 60),
              child: EmptyView(
                icon: LucideIcons.receipt,
                message: _role == _Role.buyer
                    ? 'Belum ada pembelian.'
                    : 'Belum ada barangmu yang terjual.',
              ),
            )
          else
            for (final order in orders) ...[
              OrderCard(
                repository: _repository,
                order: order,
                onTap: () => _openOrder(order),
              ),
              const SizedBox(height: SirkulaSpacing.md),
            ],
        ],
      ),
    );
  }
}

/// Kartu pintasan "Keranjang" di atas riwayat transaksi.
class _CartShortcut extends StatelessWidget {
  const _CartShortcut({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SirkulaColors.mint,
      borderRadius: BorderRadius.circular(SirkulaRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(SirkulaRadius.lg),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.all(SirkulaSpacing.lg),
          child: Row(
            children: [
              Icon(LucideIcons.shoppingCart, color: SirkulaColors.primary),
              SizedBox(width: SirkulaSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Keranjang',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: SirkulaColors.primary,
                      ),
                    ),
                    Text(
                      'Lanjutkan checkout barang thrift dan ajuan barter.',
                      style: TextStyle(
                        fontSize: 12,
                        color: SirkulaColors.textStrong,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: SirkulaColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

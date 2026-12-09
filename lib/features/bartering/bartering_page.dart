import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';

import 'offer_detail_page.dart';
import 'bartertransaction_detail_page.dart';

class BarteringPage extends StatefulWidget {
  const BarteringPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<BarteringPage> createState() => _BarteringPageState();
}

class _BarteringPageState extends State<BarteringPage> {
  List<dynamic>? _offers;
  List<dynamic>? _transactions;
  Object? _error;
  bool _loading = false;
  late bool _authenticated;
  int _request = 0;

  /// Filter penawaran: '' (semua), `incoming`, atau `outgoing`.
  String _direction = '';

  @override
  void initState() {
    super.initState();
    _authenticated = widget.api.isAuthenticated;
    widget.api.addListener(_onApiChanged);
    if (_authenticated) _load();
  }

  @override
  void didUpdateWidget(covariant BarteringPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api) {
      oldWidget.api.removeListener(_onApiChanged);
      _request++;
      _authenticated = widget.api.isAuthenticated;
      widget.api.addListener(_onApiChanged);
      _offers = null;
      _transactions = null;
      _error = null;
      _loading = false;
      if (_authenticated) _load();
    }
  }

  void _onApiChanged() {
    final authenticated = widget.api.isAuthenticated;
    if (authenticated == _authenticated) return;
    setState(() {
      _request++;
      _authenticated = authenticated;
      _offers = null;
      _transactions = null;
      _error = null;
      _loading = false;
    });
    if (authenticated) _load();
  }

  List<dynamic> _list(dynamic response) {
    final data = response is List ? response : (response as Map)['results'];
    if (data is! List) {
      throw const FormatException('Respons barter tidak valid');
    }
    return data;
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final responses = await Future.wait([
        widget.api.get(
          _direction.isEmpty
              ? 'bartering/offers/'
              : 'bartering/offers/?direction=$_direction',
        ),
        widget.api.get('bartering/transactions/'),
      ]);
      final offers = _list(responses[0]);
      final transactions = _list(responses[1]);
      if (!mounted || request != _request) return;
      setState(() {
        _offers = offers;
        _transactions = transactions;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() => _error = error);
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _openCreateOfferDialog() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF9FAF9),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CreateOfferSheet(api: widget.api),
    );
    if (created == true && mounted) {
      _load();
    }
  }

  @override
  void dispose() {
    widget.api.removeListener(_onApiChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (!_authenticated) {
      content = const _Message(
        icon: Icons.lock_outline,
        title: 'Masuk untuk melihat barter',
        description: 'Silakan masuk melalui halaman akun terlebih dahulu.',
      );
    } else if (_loading) {
      content = const Center(child: CircularProgressIndicator());
    } else if (_error != null) {
      content = _Message(
        icon: Icons.error_outline,
        title: 'Barter tidak dapat dimuat',
        description: '$_error',
        onRetry: _load,
      );
    } else if (_direction.isEmpty &&
        (_offers?.isEmpty ?? true) &&
        (_transactions?.isEmpty ?? true)) {
      content = const _Message(
        icon: Icons.swap_horiz,
        title: 'Belum ada barter',
        description: 'Penawaran dan transaksi barter Anda akan muncul di sini.',
      );
    } else {
      content = RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            Text(
              'Penawaran barter',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: const Color(0xFF1A3C2B),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final (value, label) in const [
                  ('', 'Semua'),
                  ('incoming', 'Masuk'),
                  ('outgoing', 'Keluar'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _direction == value,
                    onSelected: (_) {
                      if (_direction == value) return;
                      setState(() => _direction = value);
                      _load();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (_offers!.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(switch (_direction) {
                  'incoming' => 'Belum ada penawaran masuk.',
                  'outgoing' => 'Belum ada penawaran keluar.',
                  _ => 'Belum ada penawaran barter.',
                }),
              ),
            for (final offer in _offers!)
              _OfferCard(
                offer: Map<String, dynamic>.from(offer as Map),
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => OfferDetailPage(
                        api: widget.api,
                        offerId: offer['id'],
                      ),
                    ),
                  );
                  if (mounted) _load();
                },
              ),
            const SizedBox(height: 16),
            Text(
              'Transaksi barter',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: const Color(0xFF1A3C2B),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            if (_transactions!.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Belum ada transaksi barter.'),
              ),
            for (final transaction in _transactions!)
              _TransactionCard(
                transaction: Map<String, dynamic>.from(transaction as Map),
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TransactionDetailPage(
                        api: widget.api,
                        transactionId: transaction['id'],
                      ),
                    ),
                  );
                  if (mounted) _load();
                },
              ),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAF9),
      body: content,
      floatingActionButton: _authenticated
          ? FloatingActionButton.extended(
              onPressed: _openCreateOfferDialog,
              backgroundColor: const Color(0xFF1A3C2B),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.swap_horiz_rounded),
              label: const Text('Ajukan Barter'),
            )
          : null,
    );
  }
}

class _CreateOfferSheet extends StatefulWidget {
  const _CreateOfferSheet({required this.api});
  final ApiClient api;

  @override
  State<_CreateOfferSheet> createState() => _CreateOfferSheetState();
}

class _CreateOfferSheetState extends State<_CreateOfferSheet> {
  final _messageController = TextEditingController();
  List<dynamic> _myProducts = [];
  List<dynamic> _targetProducts = [];
  dynamic _selectedOfferedId;
  dynamic _selectedRequestedId;
  bool _loadingProducts = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  List<dynamic> _parseList(dynamic res) {
    final raw = res is List ? res : (res as Map)['results'] as List? ?? [];
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> _fetchProducts() async {
    try {
      final results = await Future.wait([
        widget.api.get('marketplace/my/products/'),
        widget.api.get('marketplace/products/?listing_type=BARTER'),
      ]);
      if (!mounted) return;
      // Backend hanya menerima produk barter yang masih tersedia: milik
      // sendiri sebagai barang yang ditawarkan, milik orang lain sebagai
      // target.
      bool barterable(dynamic p) =>
          '${p['listing_type']}'.toUpperCase() == 'BARTER' &&
          p['is_available'] != false;
      final owned = _parseList(results[0]);
      final myIds = owned.map((e) => e['id']).toSet();
      final mine = owned.where(barterable).toList();
      final others = _parseList(results[1])
          .where((e) => barterable(e) && !myIds.contains(e['id']))
          .toList();

      setState(() {
        _myProducts = mine;
        _targetProducts = others;
        if (_myProducts.isNotEmpty) {
          _selectedOfferedId = _myProducts.first['id'];
        }
        if (_targetProducts.isNotEmpty) {
          _selectedRequestedId = _targetProducts.first['id'];
        }
        _loadingProducts = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar produk: $e';
        _loadingProducts = false;
      });
    }
  }

  Future<void> _submitOffer() async {
    if (_selectedOfferedId == null || _selectedRequestedId == null) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.api.post('bartering/offers/', {
        'offered_product': _selectedOfferedId,
        'requested_product': _selectedRequestedId,
        'message': _messageController.text.trim(),
      });
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal mengirim tawaran: $e';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: _loadingProducts
          ? const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator()),
            )
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ajukan Penawaran Barter',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A3C2B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                      ),
                    ),
                  const Text(
                    'Barang yang Kamu Tawarkan',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  if (_myProducts.isEmpty)
                    const Text(
                      'Kamu belum memiliki produk barter yang tersedia.',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey),
                    )
                  else
                    DropdownButtonFormField<dynamic>(
                      initialValue: _selectedOfferedId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: _myProducts
                          .map(
                            (p) => DropdownMenuItem(
                              value: p['id'],
                              child: Text(
                                '${p['name'] ?? 'Produk #${p['id']}'}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) =>
                          setState(() => _selectedOfferedId = val),
                    ),
                  const SizedBox(height: 14),
                  const Text(
                    'Barang Target yang Diinginkan',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  if (_targetProducts.isEmpty)
                    const Text(
                      'Belum ada produk target barter yang tersedia.',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey),
                    )
                  else
                    DropdownButtonFormField<dynamic>(
                      initialValue: _selectedRequestedId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: _targetProducts
                          .map(
                            (p) => DropdownMenuItem(
                              value: p['id'],
                              child: Text(
                                '${p['name'] ?? 'Produk #${p['id']}'}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) =>
                          setState(() => _selectedRequestedId = val),
                    ),
                  const SizedBox(height: 14),
                  const Text(
                    'Pesan untuk Pemilik Barang',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _messageController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText:
                          'Halo! Apakah aku bisa barter dengan barang milikmu?',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                          (_submitting ||
                              _myProducts.isEmpty ||
                              _targetProducts.isEmpty)
                          ? null
                          : _submitOffer,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1A3C2B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _submitting
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Kirim Penawaran Barter',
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

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, required this.onTap});
  final Map<String, dynamic> offer;
  final VoidCallback onTap;

  static String _name(dynamic name, dynamic id) =>
      name is String && name.isNotEmpty ? name : '#$id';

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: Color(0xFFD5E0D8)),
    ),
    margin: const EdgeInsets.only(bottom: 12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Penawaran #${offer['id']}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: const Color(0xFF1A3C2B),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Chip(
                  backgroundColor: const Color(0xFFE8F1EA),
                  label: Text(
                    _status('${offer['status']}'),
                    style: const TextStyle(
                      color: Color(0xFF1A3C2B),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Produk ditawarkan: '
              '${_name(offer['offered_product_name'], offer['offered_product'])}',
            ),
            Text(
              'Produk diminta: '
              '${_name(offer['requested_product_name'], offer['requested_product'])}',
            ),
            if (offer['proposer_username'] case final String from
                when from.isNotEmpty)
              Text(
                'Dari @$from ke @${offer['recipient_username'] ?? '-'}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if ((offer['message'] as String? ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Pesan: ${offer['message']}'),
            ],
            if ((offer['proposer_tracking_number'] as String? ?? '').isNotEmpty)
              Text('Resi pengaju: ${offer['proposer_tracking_number']}'),
            if ((offer['recipient_tracking_number'] as String? ?? '')
                .isNotEmpty)
              Text('Resi penerima: ${offer['recipient_tracking_number']}'),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (offer['created_at'] != null)
                  Text(
                    'Dibuat: ${_date(offer['created_at'])}',
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                else
                  const SizedBox.shrink(),
                const Text(
                  'Lihat detail →',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A3C2B),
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

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({required this.transaction, this.onTap});
  final Map<String, dynamic> transaction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: Color(0xFFD5E0D8)),
    ),
    margin: const EdgeInsets.only(bottom: 12),
    child: ListTile(
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFE8F1EA),
        child: Icon(Icons.swap_horiz, color: Color(0xFF1A3C2B)),
      ),
      title: Text(
        'Transaksi #${transaction['id']}',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Color(0xFF1A3C2B),
        ),
      ),
      subtitle: Text(
        'Penawaran #${transaction['offer']}\nDibuat: ${_date(transaction['created_at'])}${transaction['completed_at'] == null ? '' : '\nSelesai: ${_date(transaction['completed_at'])}'}',
      ),
      isThreeLine: true,
      trailing: const Icon(Icons.chevron_right, color: Color(0xFF1A3C2B)),
      onTap: onTap,
    ),
  );
}

String _status(String value) => switch (value) {
  'PENDING' => 'Menunggu keputusan',
  'ACCEPTED' => 'Diterima',
  'SHIPPING' => 'Dalam pengiriman',
  'COMPLETED' => 'Selesai',
  'REJECTED' => 'Ditolak',
  'CANCELLED' => 'Dibatalkan',
  _ => value,
};

String _date(dynamic value) {
  final date = DateTime.tryParse(value.toString())?.toLocal();
  if (date == null) return value.toString();
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.description,
    this.onRetry,
  });
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: const Color(0xFF1A3C2B)),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(description, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: onRetry,
              child: const Text('Coba lagi'),
            ),
          ],
        ],
      ),
    ),
  );
}

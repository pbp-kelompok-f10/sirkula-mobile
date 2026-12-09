import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sirkula_mobile/core/api_client.dart';

import 'barter_mou_page.dart';

class OfferDetailPage extends StatefulWidget {
  const OfferDetailPage({super.key, required this.api, required this.offerId});

  final ApiClient api;
  final dynamic offerId;

  @override
  State<OfferDetailPage> createState() => _OfferDetailPageState();
}

class _OfferDetailPageState extends State<OfferDetailPage> {
  dynamic _offer;
  dynamic _offeredProduct;
  dynamic _requestedProduct;
  bool _loading = true;
  bool _acting = false;

  /// Persetujuan dari sesi ini; dipakai bila backend belum menyimpan MoU
  /// atau peran pengguna tidak dapat ditentukan.
  bool _localMouAgreed = false;
  Object? _error;

  /// `proposer` atau `recipient`; null bila peran tidak dapat ditentukan,
  /// dan dalam kasus itu semua aksi ditampilkan lalu diserahkan ke backend.
  String? _role;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.get('bartering/offers/${widget.offerId}/');
      final offer = Map<String, dynamic>.from(data as Map);

      dynamic offered;
      dynamic requested;
      try {
        final p1 = await widget.api.get(
          'marketplace/products/${offer['offered_product']}/',
        );
        offered = Map<String, dynamic>.from(p1 as Map);
      } catch (_) {}
      try {
        final p2 = await widget.api.get(
          'marketplace/products/${offer['requested_product']}/',
        );
        requested = Map<String, dynamic>.from(p2 as Map);
      } catch (_) {}

      // Pengaju memiliki produk yang ditawarkan, penerima memiliki produk
      // target. Daftar produk sendiri tetap memuat produk yang sudah tidak
      // tersedia, jadi peran tetap terbaca setelah barter diterima.
      String? role;
      try {
        final mine = await widget.api.get('marketplace/my/products/');
        final raw = mine is List ? mine : (mine as Map)['results'];
        final ids = {for (final p in raw as List) '${(p as Map)['id']}'};
        if (ids.contains('${offer['offered_product']}')) {
          role = 'proposer';
        } else if (ids.contains('${offer['requested_product']}')) {
          role = 'recipient';
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _role = role;
        _offer = offer;
        _offeredProduct = offered;
        _requestedProduct = requested;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  /// Backend mencatat persetujuan MoU per pihak sejak migrasi 0004.
  bool get _mouStoredByBackend {
    final offer = _offer as Map<String, dynamic>?;
    return offer?.containsKey('proposer_mou_agreed_at') ?? false;
  }

  bool get _mouAgreed {
    final offer = _offer as Map<String, dynamic>?;
    final role = _role;
    if (role != null && offer?['${role}_mou_agreed_at'] != null) return true;
    return _localMouAgreed;
  }

  Future<void> _openMouPage() async {
    final offer = _offer as Map<String, dynamic>?;
    final offeredMap = _offeredProduct as Map<String, dynamic>?;
    final requestedMap = _requestedProduct as Map<String, dynamic>?;

    final offeredName =
        '${offeredMap?['name'] ?? 'Produk #${offer?['offered_product']}'}';
    final requestedName =
        '${requestedMap?['name'] ?? 'Produk #${offer?['requested_product']}'}';

    final agreed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BarterMouPage(
          offerId: widget.offerId,
          offeredProductName: offeredName,
          requestedProductName: requestedName,
          createdAt: offer?['created_at'],
          initialAgreed: _mouAgreed,
        ),
      ),
    );

    if (agreed != true || !mounted || _mouAgreed) return;
    if (_mouStoredByBackend) {
      final saved = await _performAction('agree_mou');
      if (saved && mounted) setState(() => _localMouAgreed = true);
    } else {
      setState(() => _localMouAgreed = true);
    }
  }

  Future<bool> _performAction(
    String action, {
    Map<String, dynamic>? payload,
  }) async {
    setState(() => _acting = true);
    try {
      await widget.api.post(
        'bartering/offers/${widget.offerId}/$action/',
        payload ?? const <String, dynamic>{},
      );
      if (!mounted) return true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${_actionLabel(action)} berhasil diproses.')),
      );
      await _loadDetail();
      return true;
    } catch (e) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memproses aksi: $e')));
      return false;
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _showShippingDialog() async {
    final submitted = await showDialog<String>(
      context: context,
      builder: (_) => const _TrackingNumberDialog(),
    );
    if (submitted != null && submitted.isNotEmpty) {
      await _performAction('shipping', payload: {'tracking_number': submitted});
    }
  }

  @override
  Widget build(BuildContext context) {
    final offer = _offer as Map<String, dynamic>?;
    final status = '${offer?['status'] ?? ''}';

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAF9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A3C2B),
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Penawaran Barter #${widget.offerId}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            if (offer != null)
              Text(
                _statusLabel(status),
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Gagal memuat detail penawaran:\n$_error',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: _loadDetail,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Bubble Produk Target
                      Align(
                        alignment: Alignment.centerRight,
                        child: _ProductBubbleCard(
                          api: widget.api,
                          label: 'Barang Target Barter',
                          product: _requestedProduct as Map<String, dynamic>?,
                          fallbackId: offer?['requested_product'],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Bubble Pesan Penawaran
                      if ((offer?['message'] as String? ?? '').isNotEmpty) ...[
                        Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 290),
                            padding: const EdgeInsets.all(14),
                            decoration: const BoxDecoration(
                              color: Color(0xFF1A3C2B),
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(16),
                                topRight: Radius.circular(16),
                                bottomLeft: Radius.circular(16),
                              ),
                            ),
                            child: Text(
                              '${offer?['message']}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Bubble Produk yang Ditawarkan
                      Align(
                        alignment: Alignment.centerRight,
                        child: _ProductBubbleCard(
                          api: widget.api,
                          label: 'Barang yang Ditawarkan',
                          product: _offeredProduct as Map<String, dynamic>?,
                          fallbackId: offer?['offered_product'],
                          showSpecs: true,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Info Nomor Resi Pengiriman
                      if ((offer?['proposer_tracking_number'] as String? ?? '')
                              .isNotEmpty ||
                          (offer?['recipient_tracking_number'] as String? ?? '')
                              .isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFD5E0D8)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Informasi Pengiriman',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A3C2B),
                                ),
                              ),
                              const SizedBox(height: 6),
                              if ((offer?['proposer_tracking_number']
                                          as String? ??
                                      '')
                                  .isNotEmpty)
                                Text(
                                  'Resi Pengaju: ${offer?['proposer_tracking_number']}',
                                ),
                              if ((offer?['recipient_tracking_number']
                                          as String? ??
                                      '')
                                  .isNotEmpty)
                                Text(
                                  'Resi Penerima: ${offer?['recipient_tracking_number']}',
                                ),
                            ],
                          ),
                        ),

                      // Bridge menuju BarterMouPage
                      if (status == 'PENDING' || status == 'ACCEPTED') ...[
                        if (status == 'ACCEPTED') ...[
                          const Text(
                            'Pemilik produk menyetujui permintaan barter.\nSilakan isi surat persetujuan (MoU) & konfirmasi pengiriman.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: Color(0xFF1A3C2B),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        InkWell(
                          onTap: _openMouPage,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: _mouAgreed
                                  ? const Color(0xFFE8F1EA)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFF1A3C2B),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _mouAgreed
                                      ? Icons.verified_rounded
                                      : Icons.description_outlined,
                                  color: const Color(0xFF1A3C2B),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _mouAgreed
                                            ? 'MoU Barter Telah Disetujui'
                                            : 'Surat Kesepakatan Barter (MoU)',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.5,
                                          color: Color(0xFF1A3C2B),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _mouAgreed
                                            ? 'Ketuk untuk meninjau ulang isi MoU'
                                            : 'Ketuk untuk membaca & menyetujui Pasal 1–7',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF5A655E),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: Color(0xFF1A3C2B),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Panel Aksi Status
                if (_acting)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  )
                else
                  _buildActionBar(status),
              ],
            ),
    );
  }

  Widget _buildActionBar(String status) {
    final offer = _offer as Map<String, dynamic>?;
    final role = _role;
    final isRecipient = role != 'proposer';
    final isProposer = role != 'recipient';
    final myTracking = role == null
        ? ''
        : '${offer?['${role}_tracking_number'] ?? ''}';
    final iReceived = role != null && offer?['${role}_received'] == true;

    final List<Widget> buttons = [];
    String? note;

    if (status == 'PENDING') {
      if (!isRecipient) note = 'Menunggu keputusan pemilik barang.';
      buttons.addAll([
        if (isRecipient)
          Expanded(
            child: OutlinedButton(
              onPressed: () => _performAction('reject'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade700,
                side: BorderSide(color: Colors.red.shade700),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text('Tolak'),
            ),
          ),
        if (isProposer)
          Expanded(
            child: OutlinedButton(
              onPressed: () => _performAction('cancel'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF5A655E),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text('Batalkan'),
            ),
          ),
        if (isRecipient)
          Expanded(
            child: ElevatedButton(
              onPressed: () => _performAction('accept'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A3C2B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text('Terima'),
            ),
          ),
      ]);
    } else if (status == 'ACCEPTED') {
      final mouMissing = _mouStoredByBackend && !_mouAgreed;
      if (mouMissing) {
        note = 'Setujui MoU barter sebelum mengirim resi.';
      } else if (myTracking.isNotEmpty) {
        note = 'Resi Anda sudah terkirim. Menunggu resi dari pihak lain.';
      }
      buttons.add(
        Expanded(
          child: ElevatedButton.icon(
            onPressed: mouMissing ? null : _showShippingDialog,
            icon: const Icon(Icons.local_shipping_outlined),
            label: Text(
              myTracking.isNotEmpty
                  ? 'Ubah Nomor Resi'
                  : 'Konfirmasi Pengiriman (Input Resi)',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A3C2B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      );
    } else if (status == 'SHIPPING' && iReceived) {
      note = 'Anda sudah mengonfirmasi penerimaan. Menunggu pihak lain.';
    } else if (status == 'SHIPPING') {
      buttons.add(
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _performAction('received'),
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Konfirmasi Barang Diterima'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A3C2B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      );
    }

    if (buttons.isEmpty && note == null) return const SizedBox.shrink();

    final spaced = <Widget>[
      for (var i = 0; i < buttons.length; i++) ...[
        if (i > 0) const SizedBox(width: 8),
        buttons[i],
      ],
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE3EAE5))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (note != null)
            Padding(
              padding: EdgeInsets.only(bottom: buttons.isEmpty ? 0 : 10),
              child: Text(
                note,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF5A655E),
                ),
              ),
            ),
          if (spaced.isNotEmpty) Row(children: spaced),
        ],
      ),
    );
  }
}

class _ProductBubbleCard extends StatelessWidget {
  const _ProductBubbleCard({
    required this.api,
    required this.label,
    required this.product,
    required this.fallbackId,
    this.showSpecs = false,
  });

  final ApiClient api;
  final String label;
  final Map<String, dynamic>? product;
  final dynamic fallbackId;
  final bool showSpecs;

  @override
  Widget build(BuildContext context) {
    final name = product?['name'] ?? 'Produk #$fallbackId';
    final image = product?['image']?.toString() ?? '';
    final imageUrl = image.isNotEmpty
        ? Uri.parse(api.baseUrl).resolve(image).toString()
        : '';

    return Container(
      constraints: const BoxConstraints(maxWidth: 290),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A3C2B),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
          const SizedBox(height: 6),
          if (imageUrl.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                imageUrl,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            '$name',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          if (showSpecs && product != null) ...[
            const SizedBox(height: 6),
            if ((product!['brand'] ?? '').toString().isNotEmpty)
              Text(
                'Brand: ${product!['brand']}',
                style: const TextStyle(color: Colors.white, fontSize: 12.5),
              ),
            if ((product!['size'] ?? '').toString().isNotEmpty)
              Text(
                'Ukuran: ${product!['size']}',
                style: const TextStyle(color: Colors.white, fontSize: 12.5),
              ),
            if ((product!['barter_reason'] ?? '').toString().isNotEmpty)
              Text(
                'Alasan Barter: ${product!['barter_reason']}',
                style: const TextStyle(color: Colors.white, fontSize: 12.5),
              ),
            if ((product!['usage_duration'] ?? '').toString().isNotEmpty)
              Text(
                'Durasi Pemakaian: ${product!['usage_duration']}',
                style: const TextStyle(color: Colors.white, fontSize: 12.5),
              ),
          ],
        ],
      ),
    );
  }
}

String _actionLabel(String action) => switch (action) {
  'accept' => 'Penerimaan tawaran',
  'reject' => 'Penolakan tawaran',
  'cancel' => 'Pembatalan tawaran',
  'shipping' => 'Nomor resi',
  'received' => 'Konfirmasi penerimaan',
  'agree_mou' => 'Persetujuan MoU',
  _ => 'Aksi',
};

String _statusLabel(String value) => switch (value) {
  'PENDING' => 'Menunggu keputusan',
  'ACCEPTED' => 'Diterima',
  'SHIPPING' => 'Dalam pengiriman',
  'COMPLETED' => 'Selesai',
  'REJECTED' => 'Ditolak',
  'CANCELLED' => 'Dibatalkan',
  _ => value,
};

/// Dialog input nomor resi. Controllernya dimiliki State agar baru di-dispose
/// setelah animasi tutup dialog selesai.
class _TrackingNumberDialog extends StatefulWidget {
  const _TrackingNumberDialog();

  @override
  State<_TrackingNumberDialog> createState() => _TrackingNumberDialogState();
}

class _TrackingNumberDialogState extends State<_TrackingNumberDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Input Nomor Resi Pengiriman'),
      content: TextField(
        controller: _controller,
        decoration: const InputDecoration(
          labelText: 'Nomor Resi',
          hintText: 'Contoh: JP1234567890',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1A3C2B),
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Kirim Resi'),
        ),
      ],
    );
  }
}

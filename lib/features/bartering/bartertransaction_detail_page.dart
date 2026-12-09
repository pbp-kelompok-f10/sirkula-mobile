import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sirkula_mobile/core/api_client.dart';

import 'offer_detail_page.dart';

class TransactionDetailPage extends StatefulWidget {
  const TransactionDetailPage({
    super.key,
    required this.api,
    required this.transactionId,
  });

  final ApiClient api;
  final dynamic transactionId;

  @override
  State<TransactionDetailPage> createState() => _TransactionDetailPageState();
}

class _TransactionDetailPageState extends State<TransactionDetailPage> {
  dynamic _transaction;
  bool _loading = true;
  Object? _error;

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
      final data = await widget.api.get(
        'bartering/transactions/${widget.transactionId}/',
      );
      if (!mounted) return;
      setState(() {
        _transaction = Map<String, dynamic>.from(data as Map);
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

  String _formatDateTime(dynamic value) {
    if (value == null) return '-';
    final date = DateTime.tryParse(value.toString())?.toLocal();
    if (date == null) return value.toString();
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year;
    final h = date.hour.toString().padLeft(2, '0');
    final min = date.minute.toString().padLeft(2, '0');
    return '$d/$m/$y, $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final tx = _transaction as Map<String, dynamic>?;
    final isCompleted = tx?['completed_at'] != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAF9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A3C2B),
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: Text(
          'Transaksi Barter #${widget.transactionId}',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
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
                      'Gagal memuat detail transaksi:\n$_error',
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
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFD5E0D8)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: Color(0xFFE8F1EA),
                            child: Icon(
                              Icons.swap_horiz_rounded,
                              color: Color(0xFF1A3C2B),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Transaksi #${tx?['id']}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1A3C2B),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isCompleted
                                      ? 'Pertukaran Selesai'
                                      : 'Dalam Proses Pertukaran',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: isCompleted
                                        ? const Color(0xFF1A3C2B)
                                        : Colors.orange.shade800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Divider(color: Color(0xFFE3EAE5)),
                      const SizedBox(height: 10),
                      _DetailRow(
                        label: 'ID Penawaran Terkait',
                        value: '#${tx?['offer'] ?? '-'}',
                      ),
                      _DetailRow(
                        label: 'Waktu Dibuat',
                        value: _formatDateTime(tx?['created_at']),
                      ),
                      _DetailRow(
                        label: 'Waktu Selesai',
                        value: isCompleted
                            ? _formatDateTime(tx?['completed_at'])
                            : 'Belum selesai',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (tx?['offer'] != null)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => OfferDetailPage(
                              api: widget.api,
                              offerId: tx?['offer'],
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: Text('Lihat Detail Penawaran #${tx?['offer']}'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1A3C2B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFF5A655E)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A3C2B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

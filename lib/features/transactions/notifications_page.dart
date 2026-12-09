import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';
import 'package:sirkula_mobile/core/layout/layout.dart';
import 'package:sirkula_mobile/features/transactions/data/transactions_repository.dart';
import 'package:sirkula_mobile/features/transactions/order_detail_page.dart';

/// Notifikasi perubahan status pesanan (`transactions/notifications/`).
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.get('transactions/notifications/');
      final list = data is Map ? data['results'] : data;
      if (!mounted) return;
      setState(() {
        _items = [
          if (list is List)
            for (final item in list)
              if (item is Map) Map<String, dynamic>.from(item),
        ];
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiException
            ? error.message
            : 'Notifikasi tidak dapat dimuat.';
        _loading = false;
      });
    }
  }

  Future<void> _open(Map<String, dynamic> item) async {
    if (item['is_read'] != true) {
      setState(() => item['is_read'] = true);
      try {
        await widget.api.post(
          'transactions/notifications/${item['id']}/read/',
          {},
        );
      } catch (_) {
        // Status baca hanya kosmetik; detail pesanan tetap dibuka.
      }
    }
    if (!mounted || item['order'] == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrderDetailPage(
          repository: TransactionsRepository(widget.api),
          orderId: item['order'],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (_loading) {
      body = const LoadingView();
    } else if (_error != null) {
      body = ErrorView(message: _error!, onRetry: _load);
    } else if (_items.isEmpty) {
      body = const EmptyView(
        icon: Icons.notifications_none,
        message: 'Belum ada notifikasi pesanan.',
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: _items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final item = _items[index];
            final unread = item['is_read'] != true;
            return Material(
              color: unread ? SirkulaColors.mint : Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Icon(
                  unread ? Icons.notifications_active : Icons.notifications,
                  color: SirkulaColors.primary,
                ),
                title: Text(
                  '${item['message'] ?? ''}',
                  style: TextStyle(
                    fontWeight: unread ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
                subtitle: Text(_date(item['created_at'])),
                onTap: () => _open(item),
              ),
            );
          },
        ),
      );
    }
    return SirkulaPage(
      header: const SirkulaHeader(title: 'Notifikasi'),
      body: body,
    );
  }

  static String _date(dynamic value) {
    final date = DateTime.tryParse('${value ?? ''}')?.toLocal();
    if (date == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year} '
        '${two(date.hour)}:${two(date.minute)}';
  }
}

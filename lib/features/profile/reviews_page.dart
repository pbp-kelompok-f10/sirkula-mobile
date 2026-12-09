import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';
import 'package:sirkula_mobile/core/layout/layout.dart';

/// Ulasan pengguna tentang Sirkula (`core/reviews/`): baca, sukai, dan tulis
/// satu ulasan milik sendiri.
class ReviewsPage extends StatefulWidget {
  const ReviewsPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  List<Map<String, dynamic>> _reviews = [];
  String? _username;
  bool _loading = true;
  String? _error;
  final _busy = <dynamic>{};

  Map<String, dynamic>? get _mine => _username == null
      ? null
      : _reviews.where((r) => r['author'] == _username).firstOrNull;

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
      final results = await Future.wait([
        widget.api.get('core/reviews/'),
        widget.api.currentUsername(),
      ]);
      final data = results[0];
      final list = data is Map ? data['results'] : data;
      if (!mounted) return;
      setState(() {
        _username = results[1] as String?;
        _reviews = [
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
            : 'Ulasan tidak dapat dimuat.';
        _loading = false;
      });
    }
  }

  void _show(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _toggleLike(Map<String, dynamic> review) async {
    final id = review['id'];
    if (_busy.contains(id)) return;
    setState(() => _busy.add(id));
    try {
      final liked = review['liked'] == true;
      final path = 'core/reviews/$id/like/';
      final result = liked
          ? await widget.api.delete(path)
          : await widget.api.put(path, {});
      if (!mounted) return;
      setState(() {
        if (result is Map) {
          review['liked'] = result['liked'] == true;
          review['like_count'] = result['like_count'] ?? review['like_count'];
        }
      });
    } catch (error) {
      if (mounted) {
        _show(error is ApiException ? error.message : 'Gagal menyukai ulasan.');
      }
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  Future<void> _write() async {
    final mine = _mine;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ReviewForm(api: widget.api, existing: mine),
    );
    if (saved == true && mounted) {
      _show(mine == null ? 'Ulasan terkirim.' : 'Ulasan diperbarui.');
      _load();
    }
  }

  Future<void> _delete(Map<String, dynamic> review) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus ulasan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.api.delete('core/reviews/${review['id']}/');
      if (mounted) _load();
    } catch (error) {
      if (mounted) {
        _show(error is ApiException ? error.message : 'Gagal menghapus.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (_loading) {
      body = const LoadingView();
    } else if (_error != null) {
      body = ErrorView(message: _error!, onRetry: _load);
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _username == null ? null : _write,
                icon: Icon(
                  _mine == null ? Icons.rate_review_outlined : Icons.edit,
                ),
                label: Text(_mine == null ? 'Tulis ulasan' : 'Ubah ulasanku'),
              ),
            ),
            const SizedBox(height: 16),
            if (_reviews.isEmpty)
              const EmptyView(
                icon: Icons.reviews_outlined,
                message: 'Belum ada ulasan. Jadilah yang pertama!',
                compact: true,
              ),
            for (final review in _reviews) _card(review),
          ],
        ),
      );
    }
    return SirkulaPage(
      header: const SirkulaHeader(title: 'Ulasan pengguna'),
      body: body,
    );
  }

  Widget _card(Map<String, dynamic> review) {
    final own = review['author'] == _username;
    final liked = review['liked'] == true;
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: SirkulaColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '@${review['author'] ?? '-'}${own ? ' (kamu)' : ''}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: SirkulaColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text('${review['content'] ?? ''}'),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: own
                      ? 'Ulasanmu sendiri'
                      : (liked ? 'Batal suka' : 'Suka'),
                  onPressed: own || _busy.contains(review['id'])
                      ? null
                      : () => _toggleLike(review),
                  icon: Icon(
                    liked ? Icons.favorite : Icons.favorite_border,
                    color: SirkulaColors.primary,
                  ),
                ),
                Text('${review['like_count'] ?? 0}'),
                const Spacer(),
                if (own)
                  IconButton(
                    tooltip: 'Hapus ulasan',
                    onPressed: () => _delete(review),
                    icon: const Icon(Icons.delete_outline),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewForm extends StatefulWidget {
  const _ReviewForm({required this.api, this.existing});

  final ApiClient api;
  final Map<String, dynamic>? existing;

  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  late final _content = TextEditingController(
    text: '${widget.existing?['content'] ?? ''}',
  );
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _content.text.trim();
    if (text.length < 10) {
      setState(() => _error = 'Ulasan minimal 10 karakter.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final existing = widget.existing;
      if (existing == null) {
        await widget.api.post('core/reviews/', {'content': text});
      } else {
        await widget.api.patch('core/reviews/${existing['id']}/', {
          'content': text,
        });
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException
            ? error.message
            : 'Ulasan tidak dapat disimpan.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.existing == null ? 'Tulis ulasan' : 'Ubah ulasan',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: SirkulaColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _content,
            enabled: !_saving,
            maxLines: 4,
            maxLength: 1000,
            decoration: InputDecoration(
              hintText: 'Bagaimana pengalamanmu memakai Sirkula?',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Menyimpan…' : 'Kirim ulasan'),
          ),
        ],
      ),
    ),
  );
}

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';

import '../wardrobe/wardrobe_models.dart';
import '../wardrobe/wardrobe_photo.dart';
import 'outfit_preview_panel.dart';
import 'outfit_result.dart';

const _green = Color(0xff153e31);
const _cream = Color(0xfffafbf2);
const _lime = Color(0xffe0f58c);

class StylistPage extends StatefulWidget {
  const StylistPage({
    super.key,
    required this.api,
    this.routeTitle,
    this.selectedItem,
  });

  final ApiClient api;
  final String? routeTitle;

  /// Diisi dari detail Lemari: langsung mencari pasangan untuk pakaian ini.
  final ({int id, String name})? selectedItem;

  @override
  State<StylistPage> createState() => _StylistPageState();
}

class _StylistPageState extends State<StylistPage> {
  late int _session;
  int _operation = 0;
  int _historyLoad = 0;
  bool _loadingHistory = false;
  bool _working = false;
  String? _historyError;
  String? _error;
  List<OutfitResult> _history = [];
  (int?, int?) _covers = (null, null);
  OutfitResult? _current;
  ({String prompt, String? mode, String? id, int? version})? _lastRequest;
  String? _requestKey;

  @override
  void initState() {
    super.initState();
    _session = widget.api.sessionRevision;
    widget.api.addListener(_sessionChanged);
    _refreshLanding();
    if (widget.selectedItem != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _match(mode: 'selected');
      });
    }
  }

  @override
  void didUpdateWidget(covariant StylistPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.api, widget.api)) {
      oldWidget.api.removeListener(_sessionChanged);
      widget.api.addListener(_sessionChanged);
      _reset();
      _refreshLanding();
    }
  }

  void _reset() {
    _session = widget.api.sessionRevision;
    _operation++;
    _historyLoad++;
    _loadingHistory = false;
    _working = false;
    _historyError = null;
    _error = null;
    _history = [];
    _covers = (null, null);
    _current = null;
    _lastRequest = null;
    _requestKey = null;
  }

  void _sessionChanged() {
    if (_session == widget.api.sessionRevision) return;
    setState(_reset);
    _refreshLanding();
  }

  bool _valid(ApiClient api, int session) =>
      mounted &&
      identical(api, widget.api) &&
      api.isAuthenticated &&
      api.sessionRevision == session;

  String _message(Object error, String fallback) =>
      error is ApiException ? error.message : fallback;

  Future<void> _refreshLanding() =>
      Future.wait<void>([_loadHistory(), _loadRecommendationCovers()]);

  Future<void> _loadRecommendationCovers() async {
    final api = widget.api;
    if (!api.isAuthenticated) return;
    final session = api.sessionRevision;
    try {
      final results = await Future.wait([
        api.get('wardrobe/items/'),
        api.get('wardrobe/categories/'),
      ]);
      if (!_valid(api, session)) return;
      final categories = {
        for (final row
            in (results[1] as List).whereType<Map<String, dynamic>>())
          row['id']: (row['name']?.toString() ?? '').trim().toLowerCase(),
      };
      int? top;
      int? bottom;
      for (final row
          in (results[0] as List).whereType<Map<String, dynamic>>()) {
        final item = WardrobeItem.fromJson(row);
        final photoId = item.coverPhoto?.id;
        if (!item.isActive || photoId == null) continue;
        final category = categories[item.categoryId];
        if (const {'kaos', 'kemeja', 'outer'}.contains(category)) {
          top ??= photoId;
        } else if (category == 'celana') {
          bottom ??= photoId;
        }
        if (top != null && bottom != null) break;
      }
      setState(() => _covers = (top, bottom));
    } catch (_) {
      if (_valid(api, session)) setState(() => _covers = (null, null));
    }
  }

  Future<void> _loadHistory() async {
    final api = widget.api;
    if (!api.isAuthenticated) return;
    final session = api.sessionRevision;
    final load = ++_historyLoad;
    setState(() {
      _loadingHistory = true;
      _historyError = null;
    });
    try {
      final rows = await api.get('outfits/conversations/') as List;
      if (!_valid(api, session) || load != _historyLoad) return;
      final history = rows.map(OutfitResult.fromJson).toList();
      setState(() => _history = history);
    } catch (error) {
      if (!_valid(api, session) || load != _historyLoad) return;
      setState(
        () => _historyError = _message(error, 'Riwayat tidak dapat dimuat.'),
      );
    } finally {
      if (_valid(api, session) && load == _historyLoad) {
        setState(() => _loadingHistory = false);
      }
    }
  }

  Future<void> _showResult(OutfitResult entry) async {
    if (_working) return;
    final api = widget.api;
    final session = api.sessionRevision;
    final operation = ++_operation;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final row = await api.get('outfits/conversations/${entry.id}/');
      if (!_valid(api, session) || operation != _operation) return;
      _select(OutfitResult.fromJson(row), fromHistory: true);
    } catch (error) {
      if (!_valid(api, session) || operation != _operation) return;
      setState(
        () => _error = _message(error, 'Detail outfit tidak dapat dimuat.'),
      );
    } finally {
      if (_valid(api, session) && operation == _operation) {
        setState(() => _working = false);
      }
    }
  }

  void _select(OutfitResult result, {bool fromHistory = false}) {
    // Only a successful match changes recency; opening detail is a read.
    if (!fromHistory) _historyLoad++;
    setState(() {
      if (!fromHistory) {
        _loadingHistory = false;
        _historyError = null;
      }
      _current = result;
      _history = fromHistory
          ? [
              for (final item in _history)
                if (item.id == result.id) result else item,
            ]
          : [result, ..._history.where((item) => item.id != result.id)];
      _lastRequest = null;
      _requestKey = null;
    });
  }

  Future<void> _match({required String mode}) async {
    final api = widget.api;
    if (_working || !api.isAuthenticated) return;
    // Teks ini juga menjadi judul riwayat.
    final item = mode == 'selected' ? widget.selectedItem : null;
    if (mode == 'selected' && item == null) return;
    final text = switch (mode) {
      'random' => 'Acak outfit',
      'selected' => 'Pasangan untuk ${item!.name}',
      _ => 'Outfit terbaik',
    };
    // Mode "selected" selalu membuka hasil baru, bukan lanjutan percakapan.
    final selected = item == null ? _current : null;
    final request = (
      prompt: text,
      mode: mode,
      id: selected?.id,
      version: selected?.version,
    );
    if (_lastRequest != request) {
      _lastRequest = request;
      _requestKey = _uuid();
    }
    final operation = ++_operation;
    final session = api.sessionRevision;
    FocusScope.of(context).unfocus();
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final row = await api.matchOutfit(
        prompt: text,
        requestKey: _requestKey!,
        recommendation: item == null ? mode : null,
        itemId: item?.id,
        conversationId: selected?.id,
        version: selected?.version,
      );
      if (!_valid(api, session) || operation != _operation) return;
      _select(OutfitResult.fromJson(row));
    } catch (error) {
      if (!_valid(api, session) || operation != _operation) return;
      setState(() {
        _error = error is ApiException && error.statusCode == 404
            ? 'Pencocokan tidak tersedia. Server perlu mendukung pencocokan tanpa generate otomatis.'
            : error is ApiException && error.statusCode == 400
            ? _wardrobeHint(error.message)
            : _message(error, 'Pencocokan tidak dapat diselesaikan.');
      });
    } finally {
      if (_valid(api, session) && operation == _operation) {
        setState(() => _working = false);
      }
    }
  }

  /// Backend butuh minimal satu atasan dan satu celana aktif berfoto.
  String _wardrobeHint(String message) {
    final missing = [
      if (_covers.$1 == null) '1 atasan (Kaos, Kemeja, atau Outer)',
      if (_covers.$2 == null) '1 Celana',
    ];
    if (missing.isEmpty) return message;
    return '$message Tambahkan ${missing.join(' dan ')} berfoto di Lemari.';
  }

  String _uuid() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  void _startNew() {
    _operation++;
    setState(() {
      _current = null;
      _working = false;
      _error = null;
      _lastRequest = null;
      _requestKey = null;
    });
  }

  Future<void> _openHistory() async {
    final api = widget.api;
    final session = api.sessionRevision;
    final selected = await Navigator.of(context).push<OutfitResult>(
      MaterialPageRoute(
        builder: (_) => ListenableBuilder(
          listenable: api,
          builder: (_, _) => _HistoryScreen(
            entries: api.sessionRevision == session && api.isAuthenticated
                ? _history
                : const [],
          ),
        ),
      ),
    );
    if (selected != null && _valid(api, session)) await _showResult(selected);
  }

  @override
  void dispose() {
    widget.api.removeListener(_sessionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = _current;
    final authenticated = widget.api.isAuthenticated;
    return PopScope(
      canPop: current == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && current != null) _startNew();
      },
      child: Scaffold(
        backgroundColor: _cream,
        appBar: AppBar(
          backgroundColor: current == null ? _cream : _green,
          foregroundColor: current == null ? _green : Colors.white,
          leading: current == null ? null : BackButton(onPressed: _startNew),
          title: current == null
              ? (widget.routeTitle == null
                    ? const Text('Mix and Match')
                    : const Text('Ke Lemari Virtual'))
              : const Text('Sirkula AI'),
          actions: [
            if (authenticated)
              IconButton(
                onPressed: _working || _loadingHistory ? null : _openHistory,
                tooltip: 'Riwayat outfit',
                icon: const Icon(Icons.history),
              ),
            if (current != null)
              IconButton(
                onPressed: _working ? null : _startNew,
                tooltip: 'Pencocokan baru',
                icon: const Icon(Icons.add),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: !authenticated
              ? const Center(child: Text('Masuk untuk mencocokkan pakaian.'))
              : current == null
              ? _landing()
              : _result(current),
        ),
      ),
    );
  }

  Widget _landing() => RefreshIndicator(
    onRefresh: _refreshLanding,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        const Text(
          'Mix and Match',
          style: TextStyle(
            color: _green,
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Text('Temukan kombinasi dari isi lemarimu.'),
        const SizedBox(height: 16),
        Card(
          color: _green,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome, size: 16, color: _lime),
                    SizedBox(width: 6),
                    Text(
                      'Sirkula AI',
                      style: TextStyle(
                        color: _lime,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Mau pakai apa hari ini?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  _requirementHint,
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
        ..._operationFeedback(),
        if (widget.selectedItem case final item?) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _working ? null : () => _match(mode: 'selected'),
              style: FilledButton.styleFrom(backgroundColor: _green),
              icon: const Icon(Icons.join_inner, size: 18),
              label: Text('Cari pasangan untuk ${item.name}'),
            ),
          ),
        ],
        const SizedBox(height: 18),
        const _SectionTitle('Rekomendasi Outfit'),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _MatchCard(
                label: 'Outfit terbaik',
                icon: Icons.checkroom_outlined,
                api: widget.api,
                photoId: _covers.$1,
                onTap: _working ? null : () => _match(mode: 'best'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MatchCard(
                label: 'Acak outfit',
                icon: Icons.shuffle,
                api: widget.api,
                photoId: _covers.$2,
                onTap: _working ? null : () => _match(mode: 'random'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Expanded(child: _SectionTitle('Riwayat')),
            TextButton(
              onPressed: _working || _loadingHistory ? null : _openHistory,
              child: const Text('Lihat semua'),
            ),
          ],
        ),
        if (_loadingHistory) const LinearProgressIndicator(),
        if (_historyError case final message?) ...[
          Text(message),
          TextButton(
            onPressed: _loadHistory,
            child: const Text('Muat ulang riwayat'),
          ),
        ] else if (!_loadingHistory && _history.isEmpty)
          const Text('Belum ada hasil pencocokan.'),
        for (final item in _history.take(3))
          _HistoryTile(
            entry: item,
            onTap: _working ? null : () => _showResult(item),
          ),
      ],
    ),
  );

  Widget _result(OutfitResult result) => Column(
    children: [
      Expanded(
        child: ListView(
          key: ValueKey((result.id, result.version)),
          padding: const EdgeInsets.all(20),
          children: [
            if (result.prompt case final prompt?)
              Align(
                alignment: Alignment.centerRight,
                child: Card(
                  color: _green,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      prompt,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            ..._operationFeedback(),
            _SectionTitle(result.title),
            const SizedBox(height: 8),
            OutfitPreviewPanel(
              key: ValueKey((widget.api, _session, result.id, result.version)),
              api: widget.api,
              result: result,
            ),
            const SizedBox(height: 14),
            const _SectionTitle('Dari lemarimu'),
            const SizedBox(height: 8),
            if (result.pieces.isEmpty)
              const Text('Belum ada pakaian untuk hasil ini.'),
            if (result.pieces.isNotEmpty)
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: result.pieces.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, index) {
                    final piece = result.pieces[index];
                    return SizedBox(
                      width: 112,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 112,
                            height: 99,
                            child: WardrobePhotoView(
                              api: widget.api,
                              photoId: piece.photoId,
                              label: piece.name,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            piece.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
        child: _modeButtons(),
      ),
    ],
  );

  List<Widget> _operationFeedback() => [
    if (_working)
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(semanticsLabel: 'Memproses outfit'),
      ),
    if (_error case final message?)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Semantics(
          liveRegion: true,
          child: Text(
            message,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ),
  ];

  /// Dua mode yang benar-benar didukung AI: tidak ada prompt bebas.
  Widget _modeButtons() => Row(
    children: [
      Expanded(
        child: FilledButton.icon(
          onPressed: _working ? null : () => _match(mode: 'best'),
          style: FilledButton.styleFrom(backgroundColor: _green),
          icon: const Icon(Icons.checkroom_outlined, size: 18),
          label: const Text('Outfit terbaik'),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: OutlinedButton.icon(
          onPressed: _working ? null : () => _match(mode: 'random'),
          icon: const Icon(Icons.shuffle, size: 18),
          label: const Text('Acak outfit'),
        ),
      ),
    ],
  );
}

const _requirementHint =
    'AI memadukan foto di Lemari Virtual: minimal 1 atasan (Kaos/Kemeja/'
    'Outer) dan 1 Celana aktif yang berfoto. Pilih Outfit terbaik atau Acak '
    'outfit di bawah.';

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: _green,
      fontSize: 19,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.label,
    required this.icon,
    required this.api,
    this.photoId,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final ApiClient api;
  final int? photoId;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 106,
              decoration: BoxDecoration(
                color: const Color(0xffe8efdc),
                borderRadius: BorderRadius.circular(10),
              ),
              child: photoId == null
                  ? Icon(icon, color: _green, size: 34)
                  : WardrobePhotoView(api: api, photoId: photoId),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: _green,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry, this.onTap});

  final OutfitResult entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 6),
    child: ListTile(
      leading: const Icon(Icons.auto_awesome_outlined, color: _green),
      title: Text(entry.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        entry.pieces.map((piece) => piece.name).join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
}

class _HistoryScreen extends StatefulWidget {
  const _HistoryScreen({required this.entries});

  final List<OutfitResult> entries;

  @override
  State<_HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<_HistoryScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<OutfitResult>>{};
    for (final entry in widget.entries) {
      final searchable = [
        entry.title,
        ...entry.pieces.map((piece) => piece.name),
      ].join(' ').toLowerCase();
      if (!searchable.contains(_query)) continue;
      final now = DateTime.now();
      final date = entry.updatedAt;
      final label = date == null
          ? 'Sebelumnya'
          : DateUtils.isSameDay(date, now)
          ? 'Hari ini'
          : DateUtils.isSameDay(date, DateUtils.addDaysToDate(now, -1))
          ? 'Kemarin'
          : 'Sebelumnya';
      groups.putIfAbsent(label, () => []).add(entry);
    }
    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        backgroundColor: _cream,
        title: const Text('Riwayat outfit'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
              decoration: const InputDecoration(
                labelText: 'Cari riwayat',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            if (groups.isEmpty)
              Text(
                _query.isEmpty
                    ? 'Belum ada hasil pencocokan.'
                    : 'Tidak ada hasil yang cocok.',
              ),
            for (final group in groups.entries) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: _SectionTitle(group.key),
              ),
              for (final entry in group.value)
                _HistoryTile(
                  entry: entry,
                  onTap: () => Navigator.pop(context, entry),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

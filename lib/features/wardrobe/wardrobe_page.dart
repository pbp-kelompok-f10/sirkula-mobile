import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';

import '../stylist/stylist_page.dart';
import 'wardrobe_models.dart';
import 'wardrobe_create_sheet.dart';
import 'wardrobe_photo.dart';

part 'wardrobe_widgets.dart';

const _green = Color(0xff1c472f);
const _cream = Color(0xfffafbf2);
const _lime = Color(0xfff5ff8d);
const _border = Color(0xffe4e5e9);
const _muted = Color(0xff60686e);

class WardrobePage extends StatefulWidget {
  const WardrobePage({
    super.key,
    required this.api,
    this.onOpenProfile,
    this.onOpenMenu,
    this.pickPhotos = pickWardrobePhotos,
  });

  final ApiClient api;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenMenu;
  final Future<List<XFile>> Function() pickPhotos;

  @override
  State<WardrobePage> createState() => _WardrobePageState();
}

class _WardrobePageState extends State<WardrobePage> {
  bool _loading = false;
  bool _loaded = false;
  String? _error;
  List<WardrobeItem> _items = [];
  Map<int, WardrobeCategory> _categories = {};
  int? _categoryId;
  int _loadGeneration = 0;
  int _collectionRevision = 0;
  late int _sessionRevision;

  bool get _authenticated => widget.api.isAuthenticated;

  @override
  void initState() {
    super.initState();
    _sessionRevision = widget.api.sessionRevision;
    widget.api.addListener(_authChanged);
    if (_authenticated) _load();
  }

  @override
  void didUpdateWidget(covariant WardrobePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api) {
      oldWidget.api.removeListener(_authChanged);
      widget.api.addListener(_authChanged);
      _resetSession();
      if (_authenticated) _load();
    }
  }

  void _resetSession() {
    _sessionRevision = widget.api.sessionRevision;
    _loadGeneration++;
    _loading = false;
    _loaded = false;
    _error = null;
    _items = [];
    _categories = {};
    _categoryId = null;
  }

  void _authChanged() {
    if (_sessionRevision == widget.api.sessionRevision) return;
    setState(_resetSession);
    if (_authenticated) _load();
  }

  Future<void> _load() async {
    if (!_authenticated) return;
    final generation = ++_loadGeneration;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.api.get('wardrobe/items/'),
        widget.api.get('wardrobe/categories/'),
      ]);
      if (!mounted || generation != _loadGeneration) return;
      final items = (results[0] as List<dynamic>)
          .map((json) => WardrobeItem.fromJson(json as Map<String, dynamic>))
          .where((item) => item.isActive)
          .toList();
      final categories = (results[1] as List<dynamic>).map(
        (json) => WardrobeCategory.fromJson(json as Map<String, dynamic>),
      );
      setState(() {
        _items = items;
        _collectionRevision++;
        _categories = {
          for (final category in categories) category.id: category,
        };
        if (!_categories.containsKey(_categoryId)) _categoryId = null;
        _loaded = true;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _error = error is ApiException
            ? error.message
            : 'Data lemari tidak dapat dibaca.';
        if (error is ApiException &&
            (error.statusCode == 401 || error.statusCode == 403)) {
          _items = [];
          _categories = {};
          _categoryId = null;
          _loaded = false;
        }
        _loading = false;
      });
    }
  }

  Future<void> _addCategory() async {
    final api = widget.api;
    final revision = _sessionRevision;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => _AddCategorySheet(api: api),
    );
    if (mounted &&
        identical(api, widget.api) &&
        revision == _sessionRevision &&
        saved == true) {
      await _load();
    }
  }

  Future<void> _addItem() async {
    final api = widget.api;
    final revision = _sessionRevision;
    final savedCategory = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: _cream,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (context) => WardrobeCreateSheet(
        api: api,
        categories: _categories.values.toList(growable: false),
        initialCategoryId: _categoryId,
        pickPhotos: widget.pickPhotos,
      ),
    );
    if (!mounted ||
        !identical(api, widget.api) ||
        revision != _sessionRevision ||
        savedCategory == null) {
      return;
    }
    // Keep the current filter when it already shows the new item.
    if (_categoryId != null && _categoryId != savedCategory) {
      setState(() => _categoryId = null);
    }
    await _load();
  }

  void _openStylist() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) =>
            StylistPage(api: widget.api, routeTitle: 'Mix and Match'),
      ),
    );
  }

  void _openItem(WardrobeItem item) {
    final api = widget.api;
    final revision = _sessionRevision;
    final category = _categories[item.categoryId]?.name;
    final photos = [...item.images]
      ..sort((a, b) => a.position.compareTo(b.position));
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => ListenableBuilder(
        listenable: api,
        builder: (context, _) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: api.sessionRevision != revision
                ? const Text('Sesi telah berubah.')
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.displayName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(category ?? 'Tanpa kategori'),
                      if (photos.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 192,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: photos.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, index) => SizedBox(
                              width: 192,
                              child: WardrobePhotoView(
                                api: api,
                                photoId: photos[index].id,
                                label: 'Foto ${index + 1} ${item.displayName}',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    widget.api.removeListener(_authChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _categoryId == null
        ? _items
        : _items.where((item) => item.categoryId == _categoryId).toList();
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return ColoredBox(
      color: _cream,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 640 && scale <= 1.4
              ? 3
              : constraints.maxWidth >= 300 && scale <= 1.65
              ? 2
              : 1;
          final side = constraints.maxWidth > 820
              ? (constraints.maxWidth - 780) / 2
              : 20.0;
          final padding = EdgeInsets.symmetric(horizontal: side);
          return RefreshIndicator(
            onRefresh: _load,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: padding,
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 10),
                        _WardrobeHeader(
                          onOpenProfile: widget.onOpenProfile,
                          onOpenMenu: widget.onOpenMenu,
                          onAddItem: _authenticated && _loaded
                              ? _addItem
                              : null,
                        ),
                        const SizedBox(height: 12),
                        _MixAndMatchBanner(onOpen: _openStylist),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Koleksi Pakaian',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xff161816),
                                ),
                              ),
                            ),
                            if (_loaded) ...[
                              const SizedBox(width: 8),
                              Flexible(
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      '${items.length} Pakaian',
                                      textAlign: TextAlign.end,
                                      style: const TextStyle(
                                        color: _muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (_authenticated) ...[
                          const SizedBox(height: 10),
                          _CategoryFilters(
                            categories: _categories.values.toList(),
                            selected: _categoryId,
                            onSelect: (id) => setState(() => _categoryId = id),
                            onAdd: _loaded ? _addCategory : null,
                          ),
                        ],
                        const SizedBox(height: 12),
                        if (_loading && !_loaded)
                          const LinearProgressIndicator(
                            semanticsLabel: 'Memuat koleksi pakaian',
                          ),
                        if (!_authenticated)
                          _CollectionNotice(
                            message: 'Masuk ke akun untuk melihat lemari pakaian Anda.',
                            action: widget.onOpenProfile,
                            actionLabel: 'Buka Profil',
                          )
                        else if (_error != null)
                          _CollectionNotice(
                            message: _error!,
                            action: _load,
                            actionLabel: 'Coba lagi',
                          )
                        else if (_loaded && items.isEmpty)
                          _CollectionNotice(
                            message: _categoryId == null
                                ? 'Lemari Anda masih kosong.'
                                : 'Belum ada pakaian dalam kategori ini.',
                          ),
                      ],
                    ),
                  ),
                ),
                if (_authenticated && items.isNotEmpty)
                  SliverPadding(
                    padding: padding.copyWith(bottom: 16),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 16,
                        mainAxisExtent: 132 + 44 * scale,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _ItemCard(
                          key: ValueKey((
                            widget.api,
                            _sessionRevision,
                            _collectionRevision,
                            item.id,
                          )),
                          item: item,
                          api: widget.api,
                          category: _categories[item.categoryId]?.name,
                          onOpen: () => _openItem(item),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

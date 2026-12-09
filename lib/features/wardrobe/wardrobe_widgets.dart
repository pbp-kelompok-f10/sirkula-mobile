part of 'wardrobe_page.dart';

class _WardrobeHeader extends StatelessWidget {
  const _WardrobeHeader({this.onOpenProfile, this.onOpenMenu, this.onAddItem});

  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenMenu;
  final VoidCallback? onAddItem;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (onOpenMenu == null)
            Image.asset(
              'logo/sirkula.png',
              width: 128,
              color: _green,
              semanticLabel: 'Sirkula',
            )
          else
            TextButton(
              onPressed: onOpenMenu,
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Tooltip(
                message: MaterialLocalizations.of(context).openAppDrawerTooltip,
                child: Image.asset(
                  'logo/sirkula.png',
                  width: 128,
                  color: _green,
                  semanticLabel: 'Sirkula',
                ),
              ),
            ),
          if (onOpenProfile != null)
            IconButton(
              tooltip: 'Buka profil',
              onPressed: onOpenProfile,
              icon: const CircleAvatar(
                radius: 19,
                backgroundColor: Color(0xffe1e4dd),
                foregroundColor: _green,
                child: Icon(Icons.person_outline, size: 22),
              ),
            ),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          const Expanded(
            child: Text(
              'Lemari Virtual',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                color: _green,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Tambah pakaian',
            child: FilledButton.icon(
              onPressed: onAddItem,
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xffe5e9e3),
                disabledForegroundColor: _muted,
                minimumSize: const Size(70, 36),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              icon: const Icon(Icons.bookmark_add_outlined, size: 16),
              label: const Text('Baju'),
            ),
          ),
        ],
      ),
      const Text(
        'Koleksi pakaian',
        style: TextStyle(color: _green, fontSize: 14),
      ),
    ],
  );
}

class _MixAndMatchBanner extends StatelessWidget {
  const _MixAndMatchBanner({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff398b5c), Color(0xff28734e), Color(0xff2d7450)],
      ),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 158),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 9),
                    const Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Sirkula AI',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _lime,
                            ),
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.auto_awesome, size: 12, color: _lime),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Mix and Match',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Temukan outfit terbaik untuk hari ini.',
                      style: TextStyle(fontSize: 12, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    FilledButton(
                      onPressed: onOpen,
                      style: FilledButton.styleFrom(
                        backgroundColor: _lime,
                        foregroundColor: _green,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        minimumSize: const Size(0, 36),
                        textStyle: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search, size: 16),
                          SizedBox(width: 4),
                          Flexible(child: Text('Cari Outfit')),
                          SizedBox(width: 4),
                          Icon(Icons.arrow_forward, size: 15),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                  ],
                ),
              ),
              if (constraints.maxWidth >= 280 &&
                  MediaQuery.textScalerOf(context).scale(14) <= 20)
                const Padding(
                  padding: EdgeInsets.only(left: 8, right: 6),
                  child: SizedBox(
                    width: 88,
                    height: 88,
                    child: CustomPaint(painter: _ShirtIllustration()),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ShirtIllustration extends CustomPainter {
  const _ShirtIllustration();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 88, size.height / 88);
    canvas.translate(44, 44);
    canvas.rotate(-0.18);
    canvas.translate(-44, -44);
    final shirt = Path()
      ..moveTo(24, 10)
      ..quadraticBezierTo(44, 21, 61, 10)
      ..lineTo(73, 15)
      ..lineTo(87, 32)
      ..lineTo(74, 43)
      ..lineTo(65, 37)
      ..lineTo(67, 80)
      ..quadraticBezierTo(45, 85, 21, 80)
      ..lineTo(23, 37)
      ..lineTo(14, 43)
      ..lineTo(1, 32)
      ..lineTo(14, 15)
      ..close();
    canvas.drawPath(shirt, Paint()..color = const Color(0xfff5efcf));
    final seam = Paint()
      ..color = _green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawPath(
      Path()
        ..moveTo(28, 12)
        ..cubicTo(28, 30, 58, 30, 59, 11)
        ..moveTo(5, 31)
        ..lineTo(16, 39)
        ..moveTo(71, 38)
        ..lineTo(82, 31)
        ..moveTo(25, 73)
        ..quadraticBezierTo(44, 78, 63, 73),
      seam,
    );
    final patch = Paint()..color = const Color(0xff689267);
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 3; col++) {
        canvas.drawRect(
          Rect.fromLTWH(44.0 + col * 6, 45.0 + row * 6, 5, 5),
          patch,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShirtIllustration oldDelegate) => false;
}

class _CategoryFilters extends StatelessWidget {
  const _CategoryFilters({
    required this.categories,
    required this.selected,
    required this.onSelect,
    this.onAdd,
    this.onManage,
  });

  final List<WardrobeCategory> categories;
  final int? selected;
  final ValueChanged<int?> onSelect;
  final VoidCallback? onAdd;

  /// Ubah nama atau hapus kategori; dibuka lewat tekan lama pada chip atau
  /// tombol "Kelola kategori" saat sebuah kategori dipilih.
  final ValueChanged<WardrobeCategory>? onManage;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _chip(context, null, 'Semua'),
              for (final category in categories) ...[
                const SizedBox(width: 6),
                _chip(
                  context,
                  category.id,
                  category.name,
                  onLongPress: onManage == null
                      ? null
                      : () => onManage!(category),
                ),
              ],
            ],
          ),
        ),
      ),
      if (onManage != null)
        for (final category in categories)
          if (category.id == selected) ...[
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Kelola kategori',
              onPressed: () => onManage!(category),
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xffe8eaeb),
                foregroundColor: _green,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.edit_outlined, size: 19),
            ),
          ],
      const SizedBox(width: 8),
      IconButton(
        tooltip: 'Tambah kategori',
        onPressed: onAdd,
        style: IconButton.styleFrom(
          backgroundColor: const Color(0xffe8eaeb),
          foregroundColor: _green,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        icon: const Icon(Icons.add, size: 19),
      ),
    ],
  );

  Widget _chip(
    BuildContext context,
    int? id,
    String label, {
    VoidCallback? onLongPress,
  }) {
    final active = selected == id;
    return Semantics(
      selected: active,
      child: OutlinedButton(
        onPressed: () => onSelect(id),
        onLongPress: onLongPress,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          textStyle: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontSize: 12, fontWeight: FontWeight.w700),
          backgroundColor: active ? _green : Colors.white,
          foregroundColor: active ? Colors.white : _green,
          side: BorderSide(color: active ? _green : _border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 170),
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    super.key,
    required this.item,
    required this.api,
    required this.category,
    required this.onOpen,
  });

  final WardrobeItem item;
  final ApiClient api;
  final String? category;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: _border),
      borderRadius: BorderRadius.circular(8),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: WardrobePhotoView(api: api, photoId: item.coverPhoto?.id),
            ),
            const SizedBox(height: 7),
            Text(
              item.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _green,
              ),
            ),
            Text(
              category ?? 'Tanpa kategori',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: _muted),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CollectionNotice extends StatelessWidget {
  const _CollectionNotice({
    required this.message,
    this.action,
    this.actionLabel,
  });

  final String message;
  final VoidCallback? action;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Column(
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted),
        ),
        if (action != null)
          TextButton(onPressed: action, child: Text(actionLabel!)),
      ],
    ),
  );
}

class _AddCategorySheet extends StatefulWidget {
  const _AddCategorySheet({required this.api, this.existing});

  final ApiClient api;

  /// Diisi untuk mengubah nama kategori yang sudah ada.
  final WardrobeCategory? existing;

  @override
  State<_AddCategorySheet> createState() => _AddCategorySheetState();
}

class _AddCategorySheetState extends State<_AddCategorySheet> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final int _revision = widget.api.sessionRevision;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Masukkan nama kategori.');
      return;
    }
    if (_saving || _revision != widget.api.sessionRevision) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final existing = widget.existing;
      if (existing == null) {
        await widget.api.post('wardrobe/categories/', {'name': name});
      } else {
        await widget.api.patch('wardrobe/categories/${existing.id}/', {
          'name': name,
        });
      }
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException
            ? error.message
            : 'Kategori tidak dapat disimpan.';
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.api,
    builder: (context, _) {
      final sessionChanged = _revision != widget.api.sessionRevision;
      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.existing == null ? 'Tambah kategori' : 'Ubah kategori',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: _green,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                enabled: !_saving && !sessionChanged,
                maxLength: 100,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: 'Nama kategori',
                  hintText: 'Contoh: Blus',
                  border: const OutlineInputBorder(),
                  errorText: sessionChanged ? 'Sesi telah berubah.' : _error,
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _saving || sessionChanged ? null : _save,
                child: Text(_saving ? 'Menyimpan…' : 'Simpan kategori'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

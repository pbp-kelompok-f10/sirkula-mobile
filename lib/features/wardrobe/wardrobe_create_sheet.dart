import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';

import 'wardrobe_models.dart';
import 'wardrobe_photo.dart';

Future<List<XFile>> pickWardrobePhotos() => openFiles(
  acceptedTypeGroups: const [
    XTypeGroup(
      label: 'Foto pakaian',
      extensions: ['jpg', 'jpeg', 'png', 'webp'],
      mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
      uniformTypeIdentifiers: [
        'public.jpeg',
        'public.png',
        'org.webmproject.webp',
      ],
    ),
  ],
);

typedef _Photo = ({String filename, Uint8List bytes});

class WardrobeCreateSheet extends StatefulWidget {
  const WardrobeCreateSheet({
    super.key,
    required this.api,
    required this.categories,
    required this.pickPhotos,
    this.initialCategoryId,
    this.item,
  });

  final ApiClient api;
  final List<WardrobeCategory> categories;
  final Future<List<XFile>> Function() pickPhotos;
  final int? initialCategoryId;
  final WardrobeItem? item;

  @override
  State<WardrobeCreateSheet> createState() => _WardrobeCreateSheetState();
}

class _WardrobeCreateSheetState extends State<WardrobeCreateSheet> {
  static const _green = Color(0xff1c472f);
  static const _muted = Color(0xff58635b);
  static const _border = Color(0xffd7ded5);
  static const _uploadSurface = Color(0xffecf3e7);
  static const _maxPhotos = 5;
  static const _maxBytes = 5000000;

  final _form = GlobalKey<FormState>();
  final _photos = <_Photo>[];
  final _removedPhotoIds = <int>{};
  late final int _revision;

  Iterable<WardrobePhoto> get _retainedPhotos =>
      (widget.item?.images ?? const <WardrobePhoto>[]).where(
        (photo) => !_removedPhotoIds.contains(photo.id),
      );

  int get _photoCount => _retainedPhotos.length + _photos.length;
  late int? _categoryId;
  String _name = '';
  bool _picking = false;
  bool _saving = false;
  bool _submitted = false;
  String? _photoError;
  String? _submitError;

  bool get _sameSession =>
      widget.api.isAuthenticated && widget.api.sessionRevision == _revision;

  @override
  void initState() {
    super.initState();
    _revision = widget.api.sessionRevision;
    _name = widget.item?.name ?? '';
    final categoryId = widget.item == null
        ? widget.initialCategoryId
        : widget.item!.categoryId;
    _categoryId = widget.categories.any((c) => c.id == categoryId)
        ? categoryId
        : null;
    widget.api.addListener(_sessionChanged);
  }

  void _sessionChanged() {
    if (!_sameSession) {
      setState(() {
        _clearPhotos();
        _name = '';
      });
    }
  }

  Future<void> _pick() async {
    if (_picking || _saving || !_sameSession || _photoCount >= _maxPhotos) {
      return;
    }
    setState(() {
      _picking = true;
      _photoError = null;
    });
    final accepted = <_Photo>[];
    final warnings = <String>{};
    try {
      final files = await widget.pickPhotos();
      if (!mounted || !_sameSession) return;
      final available = _maxPhotos - _photoCount;
      for (final file in files) {
        if (accepted.length == available) {
          warnings.add('Maksimal 5 foto untuk satu pakaian.');
          break;
        }
        try {
          final photo = await _readPhoto(file);
          if (!mounted || !_sameSession) return;
          accepted.add(photo);
        } on FormatException catch (error) {
          warnings.add(error.message);
        } catch (_) {
          warnings.add('Ada foto yang tidak dapat dibaca.');
        }
      }
    } catch (_) {
      warnings.add('Pemilih foto tidak dapat dibuka. Coba lagi.');
    } finally {
      if (mounted) {
        setState(() {
          _picking = false;
          if (_sameSession) {
            _photos.addAll(accepted);
            _photoError = warnings.isEmpty ? null : warnings.join(' ');
          }
        });
      }
    }
  }

  Future<_Photo> _readPhoto(XFile file) async {
    final extension = file.name.split('.').last.toLowerCase();
    if (!const {'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
      throw const FormatException('Gunakan foto JPG, PNG, atau WebP.');
    }
    final length = await file.length();
    if (length == 0 || length > _maxBytes) {
      throw const FormatException(
        'Ukuran setiap foto harus 1 byte sampai 5 MB.',
      );
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > _maxBytes) {
      throw const FormatException(
        'Ukuran setiap foto harus 1 byte sampai 5 MB.',
      );
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final image = await ui.ImageDescriptor.encoded(buffer);
      image.dispose();
    } catch (_) {
      throw const FormatException('Ada file gambar yang tidak bisa dibuka.');
    } finally {
      buffer.dispose();
    }
    return (filename: file.name, bytes: bytes);
  }

  Future<void> _save() async {
    if (_saving || _picking || !_sameSession) return;
    final valid = _form.currentState!.validate();
    final categoryId = _categoryId;
    if (!valid || categoryId == null || _photoCount == 0) {
      setState(() {
        _submitted = true;
        if (_photoCount == 0) _photoError ??= 'Pilih minimal satu foto.';
      });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _submitted = true;
      _saving = true;
      _submitError = null;
    });
    try {
      final item = widget.item;
      if (item == null) {
        await widget.api.createWardrobeItem(
          name: _name.trim(),
          categoryId: categoryId,
          photos: List.of(_photos),
        );
      } else {
        await widget.api.updateWardrobeItem(
          itemId: item.id,
          name: _name.trim(),
          categoryId: categoryId,
          newPhotos: List.of(_photos),
          deletePhotoIds: _removedPhotoIds.toList(),
        );
      }
      if (mounted &&
          _sameSession &&
          ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(categoryId);
      }
    } catch (error) {
      if (mounted && _sameSession) {
        setState(() {
          _submitError = error is ApiException
              ? error.message
              : 'Pakaian belum tersimpan. Coba lagi.';
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  ImageProvider _preview(_Photo photo) =>
      ResizeImage(MemoryImage(photo.bytes), width: 320, allowUpscaling: false);

  void _clearPhotos() {
    for (final photo in _photos) {
      _preview(photo).evict();
    }
    _photos.clear();
  }

  @override
  void dispose() {
    widget.api.removeListener(_sessionChanged);
    _clearPhotos();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sameSession = _sameSession;
    final enabled = sameSession && !_saving && !_picking;
    final colors = Theme.of(context).colorScheme;
    final error = !_sameSession
        ? 'Sesi telah berubah. Buka kembali form ini.'
        : _submitError;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return PopScope(
      canPop: !_saving,
      child: Padding(
        padding: EdgeInsets.only(bottom: inset),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Form(
              key: _form,
              autovalidateMode: _submitted
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.item == null
                              ? 'Tambah pakaian'
                              : 'Edit pakaian',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: _green,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup form',
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, color: _green),
                      ),
                    ],
                  ),
                  if (widget.item == null)
                    const Text(
                      'Tambahkan item ke lemari virtualmu.',
                      style: TextStyle(color: _muted),
                    ),
                  const SizedBox(height: 16),
                  if (sameSession) _uploadArea(enabled),
                  if (_photoError != null) ...[
                    const SizedBox(height: 8),
                    _errorText(_photoError!, colors.error),
                  ],
                  const SizedBox(height: 16),
                  const Text(
                    'Nama pakaian',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _green,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    key: ValueKey(('name', sameSession)),
                    initialValue: sameSession ? _name : '',
                    enabled: enabled,
                    maxLength: 100,
                    onChanged: (value) => _name = value,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: _decoration('Masukkan nama pakaian')
                        .copyWith(counterText: ''),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Masukkan nama pakaian.'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Kategori',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _green,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<int>(
                    key: ValueKey(('category', sameSession)),
                    initialValue: sameSession ? _categoryId : null,
                    isExpanded: true,
                    decoration: _decoration('Pilih kategori'),
                    items: [
                      if (sameSession)
                        for (final category in widget.categories)
                          DropdownMenuItem(
                            value: category.id,
                            child: Text(
                              category.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                    ],
                    onChanged: enabled
                        ? (id) => setState(() => _categoryId = id)
                        : null,
                    validator: (id) =>
                        id == null ? 'Pilih kategori pakaian.' : null,
                  ),
                  if (widget.categories.isEmpty) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Tambahkan kategori dari lemari terlebih dahulu.',
                      style: TextStyle(color: _muted),
                    ),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    _errorText(error, colors.error),
                  ],
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: enabled && widget.categories.isNotEmpty
                        ? _save
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(_saving ? 'Menyimpan…' : 'Simpan'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: _border),
    ),
  );

  Widget _errorText(String text, Color color) => Semantics(
    liveRegion: true,
    child: Text(text, style: TextStyle(color: color)),
  );

  Widget _uploadArea(bool enabled) {
    if (_photoCount == 0) {
      return OutlinedButton(
        onPressed: enabled ? _pick : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: _uploadSurface,
          foregroundColor: _green,
          side: const BorderSide(color: Color(0xffbacbb6)),
          minimumSize: const Size.fromHeight(140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.upload_file_outlined, size: 27),
            const SizedBox(height: 8),
            Text(_picking ? 'Membaca foto…' : 'Tambahkan foto'),
            const SizedBox(height: 4),
            const Text(
              'JPG, PNG, atau WebP · Maks. 5 MB per foto',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: _muted),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            '$_photoCount dari $_maxPhotos foto',
            style: const TextStyle(color: _muted),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (index, photo) in _retainedPhotos.indexed)
              SizedBox.square(
                key: ValueKey(photo.id),
                dimension: 84,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    WardrobePhotoView(api: widget.api, photoId: photo.id),
                    Align(
                      alignment: Alignment.topRight,
                      child: IconButton(
                        tooltip: 'Hapus foto tersimpan ${index + 1}',
                        onPressed: enabled
                            ? () => setState(() {
                                _removedPhotoIds.add(photo.id);
                                _photoError = null;
                              })
                            : null,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.close, size: 17, color: _green),
                      ),
                    ),
                  ],
                ),
              ),
            for (final (index, photo) in _photos.indexed)
              SizedBox.square(
                key: ObjectKey(photo.bytes),
                dimension: 84,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image(
                        image: _preview(photo),
                        fit: BoxFit.cover,
                        semanticLabel: 'Pratinjau foto ${index + 1}',
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                    Align(
                      alignment: Alignment.topRight,
                      child: IconButton(
                        tooltip: 'Hapus foto ${index + 1}',
                        onPressed: enabled
                            ? () => setState(() {
                                _preview(_photos.removeAt(index)).evict();
                                _photoError = null;
                              })
                            : null,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.close, size: 17, color: _green),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        if (_photoCount < _maxPhotos)
          TextButton.icon(
            onPressed: enabled ? _pick : null,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(_picking ? 'Membaca foto…' : 'Tambah foto'),
          ),
      ],
    );
  }
}

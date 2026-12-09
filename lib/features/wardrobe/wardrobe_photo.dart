import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';

const _photoSurface = Color(0xfff2e8df);

class WardrobePhotoView extends StatefulWidget {
  const WardrobePhotoView({
    super.key,
    required this.api,
    required this.photoId,
    this.label,
  });

  final ApiClient api;
  final int? photoId;
  final String? label;

  @override
  State<WardrobePhotoView> createState() => _WardrobePhotoViewState();
}

class _WardrobePhotoViewState extends State<WardrobePhotoView> {
  Future<Uint8List>? _bytes;
  ImageProvider? _image;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant WardrobePhotoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api || oldWidget.photoId != widget.photoId) {
      _load();
    }
  }

  void _load() {
    _image?.evict();
    _image = null;
    final id = widget.photoId;
    _bytes = id == null ? null : widget.api.getWardrobePhoto(id);
  }

  @override
  void dispose() {
    _image?.evict();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: ColoredBox(
      color: _photoSurface,
      child: FutureBuilder<Uint8List>(
        future: _bytes,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done &&
              snapshot.hasData) {
            final provider = _image ??= ResizeImage(
              MemoryImage(snapshot.data!),
              width: 768,
              allowUpscaling: false,
            );
            return SizedBox.expand(
              child: Image(
                image: provider,
                fit: BoxFit.cover,
                semanticLabel: widget.label,
                excludeFromSemantics: widget.label == null,
                errorBuilder: (_, _, _) =>
                    const Center(child: _PhotoPlaceholder()),
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          }
          return const Center(child: _PhotoPlaceholder());
        },
      ),
    ),
  );
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) => const Icon(
    Icons.checkroom_outlined,
    color: Color(0xff60686e),
    semanticLabel: 'Foto tidak tersedia',
  );
}

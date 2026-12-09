import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sirkula_mobile/core/api_client.dart';

import 'outfit_result.dart';

class OutfitPreviewPanel extends StatefulWidget {
  const OutfitPreviewPanel({
    super.key,
    required this.api,
    required this.result,
  });

  final ApiClient api;
  final OutfitResult result;

  @override
  State<OutfitPreviewPanel> createState() => _OutfitPreviewPanelState();
}

class _OutfitPreviewPanelState extends State<OutfitPreviewPanel>
    with WidgetsBindingObserver {
  static const _pollInterval = Duration(seconds: 3);
  static const _pollLimit = 12;

  Timer? _poll;
  ImageProvider? _image;
  String? _status;
  String? _error;
  bool _busy = false;
  bool _requested = false;
  bool _foreground = true;
  int _checksLeft = _pollLimit;
  late final int _session = widget.api.sessionRevision;

  bool get _canRead =>
      mounted &&
      widget.api.isAuthenticated &&
      widget.api.sessionRevision == _session;
  bool get _pollScheduled => _poll?.isActive == true;
  bool get _pending => _status == 'queued' || _status == 'running';

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    if (widget.result.previewSupported && _foreground) unawaited(_read());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _poll?.cancel();
    if (_foreground &&
        widget.result.previewSupported &&
        _image == null &&
        (_status == null || _pending || _status == 'ready') &&
        !_busy) {
      _checksLeft = _pollLimit;
      unawaited(_read());
    }
  }

  Future<void> _read({bool generate = false}) async {
    if (!_canRead || !_foreground || _busy) return;
    if (generate && (_requested || _status != 'not_generated')) return;
    _poll?.cancel();
    setState(() {
      _busy = true;
      _error = null;
      if (generate) _requested = true;
    });
    final result = widget.result;
    try {
      final status = generate
          ? await widget.api.generateOutfitPreview(result.id, result.version)
          : await widget.api.getOutfitPreviewStatus(result.id, result.version);
      if (!_canRead) return;
      setState(() => _status = status);
      if (status == 'ready' && _foreground && _image == null) {
        final bytes = await widget.api.getOutfitPreviewImage(
          result.id,
          result.version,
        );
        if (!_canRead) return;
        setState(
          () => _image = ResizeImage(
            MemoryImage(bytes),
            width: 960,
            allowUpscaling: false,
          ),
        );
      }
    } catch (error) {
      if (!_canRead) return;
      setState(() {
        final code = error is ApiException ? error.code : null;
        if (error is ApiException && error.statusCode == 404) {
          _status = 'stale';
        } else if (code == 'preview_disabled') {
          _status = 'disabled';
        } else if (code == 'preview_limit') {
          _status = 'limit_reached';
        } else {
          _error = error is ApiException
              ? error.message
              : 'Preview tidak dapat dimuat.';
        }
      });
    } finally {
      if (_canRead) {
        setState(() => _busy = false);
        if (_pending && _error == null && _foreground && _checksLeft > 0) {
          _checksLeft--;
          _poll = Timer(_pollInterval, () => unawaited(_read()));
        }
      }
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _image?.evict();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String get _description {
    if (!widget.result.previewSupported) {
      return 'Preview tidak tersedia untuk hasil ini.';
    }
    if (_error case final error?) return error;
    return switch (_status) {
      'not_generated' when _requested =>
        'Permintaan terkirim. Cek status untuk memastikan hasilnya.',
      'not_generated' => 'Buat gambar dari pasangan pakaian ini.',
      'queued' => 'Preview masuk antrean.',
      'running' => 'Gambar preview sedang dibuat.',
      'ready' =>
        _image == null ? 'Memuat gambar preview…' : 'Gambar simulasi outfit',
      'stale' => 'Pasangan ini sudah berubah. Cari kombinasi baru.',
      'disabled' => 'Pembuatan preview sedang dinonaktifkan.',
      'limit_reached' => 'Kuota preview telah habis.',
      'failed_or_unknown' =>
        'Preview gagal atau statusnya belum dapat dipastikan.',
      null => 'Memeriksa status preview…',
      _ => 'Status preview belum tersedia.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (image != null)
              AspectRatio(
                aspectRatio: 4 / 5,
                child: Image(
                  image: image,
                  fit: BoxFit.contain,
                  semanticLabel: 'Gambar simulasi outfit',
                  errorBuilder: (_, _, _) => const Center(
                    child: Text('Gambar tidak dapat ditampilkan.'),
                  ),
                ),
              )
            else
              Container(
                height: 88,
                decoration: BoxDecoration(
                  color: const Color(0xffe8efdc),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.image_outlined,
                  color: Color(0xff153e31),
                  size: 32,
                ),
              ),
            const SizedBox(height: 8),
            Semantics(liveRegion: true, child: Text(_description)),
            if (_busy || (_pending && _pollScheduled)) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(
                semanticsLabel: 'Memproses preview',
              ),
            ],
            if (_status == 'not_generated' && !_requested && _error == null)
              FilledButton(
                onPressed: _busy ? null : () => _read(generate: true),
                child: const Text('Buat preview'),
              )
            else if (!_busy &&
                widget.result.previewSupported &&
                (_error != null ||
                    (_pending && !_pollScheduled) ||
                    _status == 'failed_or_unknown' ||
                    (_status == 'not_generated' && _requested)))
              OutlinedButton(
                onPressed: () {
                  _checksLeft = _pollLimit;
                  unawaited(_read());
                },
                child: const Text('Cek status preview'),
              ),
          ],
        ),
      ),
    );
  }
}

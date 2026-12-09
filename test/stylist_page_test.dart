import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/stylist/stylist_page.dart';

const _id = '84450fa9-06ee-4818-be3d-e35eddd1094b';
const _recentId = '84450fa9-06ee-4818-be3d-e35eddd1094c';
const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAAEElEQVR4nGNI6i+CIwbiOABAMhYxW+g4hQAAAABJRU5ErkJggg==';

Map<String, Object> _result({int version = 1}) => {
  'id': _id,
  'version': version,
  'title': 'Kasual untuk kuliah',
  'updated_at': DateTime.now().toIso8601String(),
  'messages': [
    {'role': 'user', 'content': 'Untuk kuliah'},
    {'role': 'assistant', 'content': 'Balasan lama yang tidak ditampilkan'},
  ],
  'result': {
    'match': {'match_mode': 'best'},
    'pieces': [
      {
        'name': 'Kaos Putih',
        'image': {
          'kind': 'url',
          'url': 'https://example.test/api/v1/wardrobe/photos/7/',
        },
      },
      {
        'name': 'Celana Krem',
        'image': {'kind': 'unavailable'},
      },
    ],
  },
};

class _StylistApi extends ApiClient {
  bool signedIn = true;
  int session = 0;
  int generations = 0;
  int statusReads = 0;
  final images = <(String, int)>[];
  final paths = <String>[];
  final photos = <int>[];
  final requests = <(String, String?, String?, int?, String)>[];
  final itemIds = <int?>[];
  final statusQueue = <String>[];
  List<Map<String, Object>> history = [];
  Completer<dynamic>? pendingMatch;
  Object? generateError;
  Object? matchError;
  String generationResult = 'queued';

  @override
  bool get isAuthenticated => signedIn;
  @override
  int get sessionRevision => session;

  void switchAccount() {
    history = [];
    session++;
    notifyListeners();
  }

  @override
  Future<dynamic> get(String path) async {
    paths.add(path);
    return path == 'outfits/conversations/' ? history : _result();
  }

  @override
  Future<dynamic> matchOutfit({
    required String prompt,
    required String requestKey,
    String? recommendation,
    String? conversationId,
    int? version,
    int? itemId,
  }) async {
    itemIds.add(itemId);
    requests.add((prompt, recommendation, conversationId, version, requestKey));
    if (matchError case final error?) throw error;
    return pendingMatch?.future ?? _result(version: (version ?? 0) + 1);
  }

  @override
  Future<String> generateOutfitPreview(
    String conversationId,
    int version,
  ) async {
    expect((conversationId, version), (_id, 1));
    generations++;
    if (generateError case final error?) throw error;
    return generationResult;
  }

  @override
  Future<String> getOutfitPreviewStatus(
    String conversationId,
    int version,
  ) async {
    expect(conversationId, _id);
    statusReads++;
    return statusQueue.isEmpty ? 'not_generated' : statusQueue.removeAt(0);
  }

  @override
  Future<Uint8List> getOutfitPreviewImage(
    String conversationId,
    int version,
  ) async {
    images.add((conversationId, version));
    return base64Decode(_png);
  }

  @override
  Future<Uint8List> getWardrobePhoto(int id) async {
    photos.add(id);
    return base64Decode(_png);
  }
}

Future<void> _open(
  WidgetTester tester,
  _StylistApi api, {
  ({int id, String name})? selectedItem,
}) async {
  addTearDown(api.dispose);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(375, 812);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: StylistPage(api: api, selectedItem: selectedItem),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('opening with a wardrobe item matches it in selected mode', (
    tester,
  ) async {
    final api = _StylistApi();
    await _open(tester, api, selectedItem: (id: 12, name: 'Kemeja Hitam'));

    expect(api.requests.single.$1, 'Pasangan untuk Kemeja Hitam');
    expect(api.requests.single.$2, isNull);
    expect(api.requests.single.$3, isNull);
    expect(api.itemIds.single, 12);
  });

  testWidgets(
    'matching reads status first, then explicit preview polls and opens the private image',
    (tester) async {
      final api = _StylistApi()
        ..statusQueue.addAll(['not_generated', 'running', 'ready']);
      await _open(tester, api);
      await tester.tap(find.text('Acak outfit'));
      await tester.pumpAndSettle();
      expect(api.requests.single.$1, 'Acak outfit');
      expect(api.requests.single.$2, 'random');
      expect(api.generations, 0);
      expect(api.photos, contains(7));
      expect(find.text('Balasan lama yang tidak ditampilkan'), findsNothing);
      final generate = find.text('Buat preview');
      await tester.ensureVisible(generate);
      await tester.tap(generate);
      await tester.pump();
      await tester.pump();
      expect(api.generations, 1);
      expect(find.text('Preview masuk antrean.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Gambar preview sedang dibuat.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(api.images, [(_id, 1)]);
      expect(find.text('Gambar simulasi outfit'), findsOneWidget);
      expect(api.generations, 1);
    },
  );

  testWidgets('timeout recovers via status and never repeats generation', (
    tester,
  ) async {
    final api = _StylistApi()
      ..generateError = const ApiException('Waktu habis.')
      ..statusQueue.addAll(['not_generated', 'failed_or_unknown']);
    await _open(tester, api);
    await tester.tap(find.text('Outfit terbaik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat preview'));
    await tester.pumpAndSettle();
    expect(find.text('Waktu habis.'), findsOneWidget);
    await tester.tap(find.text('Cek status preview'));
    await tester.pumpAndSettle();
    expect(api.statusReads, 2);
    expect(api.generations, 1);
    expect(find.text('Buat preview'), findsNothing);
    expect(find.textContaining('Preview gagal'), findsOneWidget);
  });

  testWidgets(
    'history filters entries and opens fresh detail without generating',
    (tester) async {
      final api = _StylistApi()
        ..history = [_result()]
        ..statusQueue.add('stale');
      await _open(tester, api);
      await tester.tap(find.byTooltip('Riwayat outfit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'tidak ada');
      await tester.pumpAndSettle();
      expect(find.text('Tidak ada hasil yang cocok.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'celana');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kasual untuk kuliah'));
      await tester.pumpAndSettle();
      expect(api.paths, contains('outfits/conversations/$_id/'));
      expect(find.textContaining('Pasangan ini sudah berubah'), findsOneWidget);
      expect(api.generations, 0);
      expect(api.images, isEmpty);
    },
  );

  testWidgets(
    'matching retry reuses its key and a new account ignores the old response',
    (tester) async {
      final api = _StylistApi()
        ..matchError = const ApiException('Koneksi terputus.');
      await _open(tester, api);
      await tester.tap(find.text('Outfit terbaik'));
      await tester.pumpAndSettle();
      api.matchError = null;
      api.pendingMatch = Completer<dynamic>();
      await tester.tap(find.text('Outfit terbaik'));
      await tester.pump();
      expect(api.requests.length, 2);
      expect(api.requests.first.$5, api.requests.last.$5);
      api.switchAccount();
      await tester.pumpAndSettle();
      api.pendingMatch!.complete(_result());
      await tester.pumpAndSettle();
      expect(find.text('Kasual untuk kuliah'), findsNothing);
      expect(api.statusReads, 0);
    },
  );

  testWidgets(
    'rematching uses the current conversation version and stops previous polling',
    (tester) async {
      final api = _StylistApi()
        ..statusQueue.addAll(['queued', 'not_generated']);
      await _open(tester, api);
      await tester.tap(find.text('Outfit terbaik'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Acak outfit'));
      await tester.pumpAndSettle();
      final request = api.requests.last;
      expect((request.$3, request.$4), (_id, 1));
      expect(api.statusReads, 2);
      await tester.pump(const Duration(seconds: 4));
      expect(api.statusReads, 2);
      expect(api.generations, 0);
    },
  );

  testWidgets('opening an older result does not reorder recent history', (
    tester,
  ) async {
    final api = _StylistApi()
      ..history = [
        {..._result(), 'id': _recentId, 'title': 'Hasil terbaru'},
        _result(),
      ];
    await _open(tester, api);
    await tester.tap(find.byTooltip('Riwayat outfit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kasual untuk kuliah'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Pencocokan baru'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Riwayat outfit'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Hasil terbaru')).dy,
      lessThan(tester.getTopLeft(find.text('Kasual untuk kuliah')).dy),
    );
  });

  testWidgets(
    'shows progress through the final poll and then offers a status check',
    (tester) async {
      final api = _StylistApi()..statusQueue.addAll(List.filled(14, 'queued'));
      await _open(tester, api);
      await tester.tap(find.text('Outfit terbaik'));
      await tester.pump();
      await tester.pump();
      for (var read = 1; read <= 11; read++) {
        await tester.pump(const Duration(seconds: 3));
        await tester.pump();
      }
      expect(api.statusReads, 12);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is LinearProgressIndicator &&
              widget.semanticsLabel == 'Memproses preview',
        ),
        findsOneWidget,
      );
      expect(find.text('Cek status preview'), findsNothing);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(api.statusReads, 13);
      expect(find.text('Cek status preview'), findsOneWidget);
      expect(api.generations, 0);
    },
  );

  for (final (code, status, text) in [
    ('preview_disabled', 403, 'Pembuatan preview sedang dinonaktifkan.'),
    ('preview_limit', 429, 'Kuota preview telah habis.'),
  ]) {
    testWidgets('a $code response shows its state without retrying', (
      tester,
    ) async {
      final api = _StylistApi()
        ..generateError = ApiException(
          'Pesan backend',
          statusCode: status,
          code: code,
        );
      await _open(tester, api);
      await tester.tap(find.text('Outfit terbaik'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buat preview'));
      await tester.pumpAndSettle();

      expect(find.text(text), findsOneWidget);
      expect(find.text('Buat preview'), findsNothing);
      expect(find.text('Cek status preview'), findsNothing);
      // Foto asli pasangan tetap tampil.
      expect(find.text('Kaos Putih'), findsOneWidget);
      expect(find.text('Celana Krem'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      expect(api.generations, 1);
    });
  }

  testWidgets('a wardrobe that is not ready explains what is missing', (
    tester,
  ) async {
    final api = _StylistApi()
      ..matchError = const ApiException(
        'Tambahkan pakaian aktif dengan foto di Wardrobe terlebih dahulu.',
        statusCode: 400,
      );
    await _open(tester, api);
    await tester.tap(find.text('Acak outfit'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Tambahkan pakaian aktif dengan foto di Wardrobe terlebih dahulu. '
        'Tambahkan 1 atasan (Kaos, Kemeja, atau Outer) dan 1 Celana berfoto '
        'di Lemari.',
      ),
      findsOneWidget,
    );
    expect(api.requests.single.$2, 'random');
  });

  testWidgets('service errors from the backend are shown as sent', (
    tester,
  ) async {
    final api = _StylistApi()
      ..matchError = const ApiException(
        'Pakaian sedang disinkronkan. Tunggu sebentar lalu coba kembali.',
        statusCode: 409,
        code: 'busy',
      );
    await _open(tester, api);
    await tester.tap(find.text('Outfit terbaik'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Pakaian sedang disinkronkan. Tunggu sebentar lalu coba kembali.',
      ),
      findsOneWidget,
    );
  });
}

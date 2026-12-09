import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/wardrobe/wardrobe_page.dart';

class _WardrobeApi extends ApiClient {
  final requestedPhotos = <int>[];
  final requestedPaths = <String>[];
  final categories = <Map<String, Object>>[
    {'id': 1, 'name': 'Kaos'},
    {'id': 2, 'name': 'Celana'},
    {'id': 3, 'name': 'Kemeja'},
    {'id': 4, 'name': 'Kategori dengan nama yang sangat panjang'},
  ];
  bool signedIn = true;
  int uploads = 0;
  Completer<void>? uploadGate;
  ApiException? uploadError;
  Map<String, Object>? createdItem;
  List<String> uploadedFilenames = [];

  @override
  Future<Map<String, dynamic>> createWardrobeItem({
    required String name,
    required int categoryId,
    required List<({String filename, Uint8List bytes})> photos,
  }) async {
    uploads++;
    uploadedFilenames = photos.map((photo) => photo.filename).toList();
    await uploadGate?.future;
    if (uploadError case final error?) throw error;
    final item = {
      'id': 42,
      'name': name,
      'category': categoryId,
      'status': 'active',
    };
    createdItem = item;
    return item;
  }

  String? editedName;
  List<int> removedPhotoIds = [];
  bool deleted = false;

  @override
  Future<Map<String, dynamic>> updateWardrobeItem({
    required int itemId,
    required String name,
    required int categoryId,
    required List<({String filename, Uint8List bytes})> newPhotos,
    required List<int> deletePhotoIds,
  }) async {
    expect(itemId, 1);
    expect(categoryId, 3);
    expect(newPhotos, isEmpty);
    removedPhotoIds = deletePhotoIds;
    editedName = name;
    return {'id': itemId};
  }

  @override
  Future<void> deleteWardrobeItem(int itemId) async {
    expect(itemId, 1);
    deleted = true;
  }

  int revision = 0;

  @override
  bool get isAuthenticated => signedIn;

  @override
  int get sessionRevision => revision;

  void signOut() {
    signedIn = false;
    revision++;
    notifyListeners();
  }

  @override
  Future<dynamic> get(String path) async {
    requestedPaths.add(path);
    return switch (path) {
      'wardrobe/categories/' => categories,
      'wardrobe/items/1/' => {
        'id': 1,
        'name': editedName ?? 'Kemeja Hitam Terbaru',
        'status': 'active',
        'category': 3,
        'images': [
          {'id': 13, 'position': 1, 'url': '/photo/'},
          {'id': 14, 'position': 2, 'url': '/photo-2/'},
        ],
      },
      'wardrobe/items/' => [
        ?createdItem,
        if (!deleted)
          {
            'id': 1,
            'name': editedName ?? 'Kaos Hitam',
            'status': 'active',
            'category': 1,
            'images': [
              {'id': 12, 'position': 2, 'url': '/second/'},
              {'id': 11, 'position': 1, 'url': '/first/'},
            ],
          },
        {'id': 2, 'name': 'Jeans Biru', 'status': 'active', 'category': 2},
        {'id': 3, 'name': 'Blus Satin', 'status': 'active', 'category': null},
        {'id': 4, 'name': 'Draft Rahasia', 'status': 'draft', 'category': 1},
      ],
      _ => <dynamic>[],
    };
  }

  @override
  Future<dynamic> post(String path, Map<String, dynamic> data) async {
    expect(path, 'wardrobe/categories/');
    categories.add({'id': 5, 'name': data['name'] as String});
    return categories.last;
  }

  @override
  Future<dynamic> patch(String path, Map<String, dynamic> data) async {
    final id = int.parse(path.split('/')[2]);
    categories.firstWhere((c) => c['id'] == id)['name'] =
        data['name'] as String;
    requestedPaths.add('PATCH:$path');
    return {'id': id, 'name': data['name']};
  }

  @override
  Future<dynamic> delete(String path) async {
    final id = int.parse(path.split('/')[2]);
    categories.removeWhere((c) => c['id'] == id);
    requestedPaths.add('DELETE:$path');
    return null;
  }

  @override
  Future<Uint8List> getWardrobePhoto(int photoId) async {
    requestedPhotos.add(photoId);
    throw const ApiException('Foto tidak tersedia.', statusCode: 404);
  }
}

void main() {
  for (final (size, scale) in [
    (const Size(375, 812), 1.0),
    (const Size(812, 375), 1.0),
    (const Size(375, 812), 2.0),
  ]) {
    testWidgets(
      'lays out Wardrobe at ${size.width}×${size.height}, text scale $scale',
      (tester) async {
        final api = _WardrobeApi();
        addTearDown(api.dispose);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(body: WardrobePage(api: api)),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Lemari Virtual'), findsOneWidget);
        expect(find.text('Mix and Match'), findsOneWidget);
        expect(tester.takeException(), isNull);
        if (size.width == 375 && scale == 1) {
          expect(find.text('Kaos Hitam'), findsOneWidget);
          expect(find.text('Jeans Biru'), findsOneWidget);
          expect(find.text('Draft Rahasia'), findsNothing);
          expect(find.text('3 Pakaian'), findsOneWidget);
          expect(api.requestedPhotos, [11]);

          await tester.tap(find.widgetWithText(OutlinedButton, 'Kaos'));
          await tester.pumpAndSettle();
          expect(find.text('Jeans Biru'), findsNothing);
          expect(find.text('1 Pakaian'), findsOneWidget);

          api.signOut();
          await tester.pumpAndSettle();
          expect(find.text('Kaos Hitam'), findsNothing);
          expect(find.textContaining('Masuk ke akun'), findsOneWidget);
        }
      },
    );
  }

  testWidgets('opens fresh clothing detail and clears it on sign-out', (
    tester,
  ) async {
    final api = _WardrobeApi();
    addTearDown(api.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WardrobePage(api: api)),
      ),
    );
    await tester.pumpAndSettle();
    final card = find.text('Kaos Hitam');
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();

    expect(api.requestedPaths, contains('wardrobe/items/1/'));
    expect(find.text('Kemeja Hitam Terbaru'), findsOneWidget);
    expect(api.requestedPhotos, contains(13));

    api.signOut();
    await tester.pumpAndSettle();
    expect(find.text('Kemeja Hitam Terbaru'), findsNothing);
    expect(find.text('Sesi telah berubah.'), findsOneWidget);
  });

  testWidgets(
    'edits from detail, refreshes, and deletes only after confirmation',
    (tester) async {
      final api = _WardrobeApi();
      addTearDown(api.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: WardrobePage(api: api)),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> tapVisible(Finder target) async {
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tapVisible(find.text('Kaos Hitam'));
      await tapVisible(find.text('Edit'));
      expect(find.text('Kemeja Hitam Terbaru'), findsWidgets);
      await tapVisible(find.byTooltip('Hapus foto tersimpan 1'));
      final name = find.byType(TextFormField);
      await tester.ensureVisible(name);
      await tester.enterText(name, 'Kemeja untuk demo');
      await tapVisible(find.text('Simpan'));
      expect(api.removedPhotoIds, [13]);
      expect(find.text('Kemeja untuk demo'), findsOneWidget);

      await tapVisible(find.text('Kemeja untuk demo'));
      await tapVisible(find.text('Hapus'));
      await tapVisible(find.text('Batal'));
      expect(api.deleted, isFalse);
      await tapVisible(find.text('Hapus'));
      await tapVisible(find.text('Hapus permanen'));
      expect(api.deleted, isTrue);
      expect(find.text('Kemeja untuk demo'), findsNothing);
    },
  );

  testWidgets('adds a category and links the banner to the existing Stylist', (
    tester,
  ) async {
    final api = _WardrobeApi();
    addTearDown(api.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WardrobePage(api: api)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah kategori'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  Outer  ');
    await tester.tap(find.text('Simpan kategori'));
    await tester.pumpAndSettle();
    expect(api.categories.last['name'], 'Outer');
    expect(
      api.requestedPaths.where((path) => path == 'wardrobe/categories/'),
      hasLength(2),
    );

    await tester.tap(find.text('Cari Outfit'));
    await tester.pumpAndSettle();
    expect(find.text('Rekomendasi Outfit'), findsOneWidget);
    expect(api.requestedPaths, contains('outfits/conversations/'));
  });

  testWidgets('renames and deletes a category', (tester) async {
    final api = _WardrobeApi();
    addTearDown(api.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WardrobePage(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Kelola kategori'), findsNothing);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Kemeja'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kelola kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah nama'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah kategori'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Kemeja Flanel');
    await tester.tap(find.text('Simpan kategori'));
    await tester.pumpAndSettle();
    expect(api.requestedPaths, contains('PATCH:wardrobe/categories/3/'));
    expect(
      find.widgetWithText(OutlinedButton, 'Kemeja Flanel'),
      findsOneWidget,
    );

    await tester.longPress(
      find.widgetWithText(OutlinedButton, 'Kemeja Flanel'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(api.requestedPaths, contains('DELETE:wardrobe/categories/3/'));
    expect(find.widgetWithText(OutlinedButton, 'Kemeja Flanel'), findsNothing);
  });

  testWidgets('validates, previews and submits active clothing at phone size', (
    tester,
  ) async {
    const png =
        'iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAAEElEQVR4nGNI6i+CIwbiOABAMhYxW+g4hQAAAABJRU5ErkJggg==';
    XFile photo(String name) =>
        XFile.fromData(base64Decode(png), path: name, name: name);
    final api = _WardrobeApi()..uploadGate = Completer<void>();
    final files = [
      XFile.fromData(
        Uint8List(5000001),
        path: 'oversize.png',
        name: 'oversize.png',
      ),
      for (var n = 1; n <= 6; n++) photo('foto-$n.png'),
    ];
    addTearDown(api.dispose);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 812);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WardrobePage(api: api, pickPhotos: () async => files),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Baju'));
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Simpan');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Masukkan nama pakaian.'), findsOneWidget);
    expect(find.text('Pilih kategori pakaian.'), findsOneWidget);
    expect(find.text('Pilih minimal satu foto.'), findsOneWidget);
    expect(api.uploads, 0);

    final upload = find.text('Tambahkan foto');
    await tester.ensureVisible(upload);
    await tester.runAsync(() async {
      await tester.tap(upload);
      await tester.pumpAndSettle();
      for (var attempt = 0; attempt < 30; attempt++) {
        if (find.text('5 dari 5 foto').evaluate().isNotEmpty) return;
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    await tester.pumpAndSettle();
    expect(find.text('5 dari 5 foto'), findsOneWidget);
    expect(find.textContaining('5 MB'), findsOneWidget);
    expect(find.textContaining('Maksimal 5 foto'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Hapus foto 1'));
    await tester.tap(find.byTooltip('Hapus foto 1'));
    await tester.pumpAndSettle();
    expect(find.text('4 dari 5 foto'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '  Kemeja Linen  ');
    await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kemeja').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(api.uploads, 1);
    expect(find.widgetWithText(FilledButton, 'Menyimpan…'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Menyimpan…'))
          .onPressed,
      isNull,
    );
    expect(api.uploadedFilenames, [
      'foto-2.png',
      'foto-3.png',
      'foto-4.png',
      'foto-5.png',
    ]);

    api.uploadError = const ApiException('Unggahan ditolak.', statusCode: 400);
    api.uploadGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Unggahan ditolak.'), findsOneWidget);
    expect(find.text('  Kemeja Linen  '), findsOneWidget);
    expect(find.text('4 dari 5 foto'), findsOneWidget);
    expect(
      api.requestedPaths.where((path) => path == 'wardrobe/items/'),
      hasLength(1),
    );

    api.uploadError = null;
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Tambah pakaian'), findsNothing);
    expect(api.createdItem, {
      'id': 42,
      'name': 'Kemeja Linen',
      'category': 3,
      'status': 'active',
    });
    expect(find.text('Kemeja Linen'), findsOneWidget);
    expect(find.text('4 Pakaian'), findsOneWidget);
    expect(
      api.requestedPaths.where((path) => path == 'wardrobe/items/'),
      hasLength(2),
    );
  });

  testWidgets(
    'opens and closes the form on a small landscape viewport with keyboard',
    (tester) async {
      final api = _WardrobeApi();
      addTearDown(api.dispose);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(680, 320);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: Scaffold(body: WardrobePage(api: api)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Baju'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 120);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tutup form'));
      await tester.pumpAndSettle();
      expect(find.text('Tambah pakaian'), findsNothing);
      expect(api.uploads, 0);
    },
  );
}

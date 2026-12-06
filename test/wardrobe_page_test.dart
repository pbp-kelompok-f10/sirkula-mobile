import 'dart:typed_data';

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
      'wardrobe/items/' => [
        {
          'id': 1,
          'name': 'Kaos Hitam',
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
    expect(find.text('Percakapan Anda'), findsOneWidget);
    expect(api.requestedPaths, contains('outfits/conversations/'));
  });
}

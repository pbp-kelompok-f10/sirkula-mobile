import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/discovery/discovery_page.dart';

class MockDiscoveryApiClient extends ApiClient {
  MockDiscoveryApiClient({this.authenticated = false});

  bool authenticated;
  bool failLocations = false;
  final List<String> requestedPaths = <String>[];
  final List<Map<String, dynamic>> savedPlaces = <Map<String, dynamic>>[];
  int _nextSavedId = 1;

  @override
  bool get isAuthenticated => authenticated;

  @override
  Future<dynamic> get(String path) async {
    requestedPaths.add(path);
    if (path.startsWith('marketplace/map/locations/')) {
      if (failLocations && path == 'marketplace/map/locations/') {
        throw const ApiException('Server mati');
      }
      return [
        {
          'name': 'Jakarta Pusat',
          'slug': 'jakarta-pusat',
          'region_type': 'city',
          'address': 'Menteng, Jakarta Pusat',
          'latitude': -6.19,
          'longitude': 106.83,
        },
        {
          'name': 'Depok',
          'slug': 'depok',
          'region_type': 'city',
          'address': 'Margonda, Depok',
          'latitude': -6.40,
          'longitude': 106.82,
        },
      ];
    }
    if (path.startsWith('marketplace/map/geocode/')) {
      return {
        'results': [
          {
            'label': 'Jl. Cikini Raya, Menteng',
            'latitude': -6.192,
            'longitude': 106.841,
          },
        ],
      };
    }
    if (path.startsWith('marketplace/map/reverse-geocode/')) {
      return {
        'result': {'label': 'Menteng, Jakarta Pusat'},
      };
    }
    if (path.startsWith('marketplace/map/saved-places/')) {
      return List<Map<String, dynamic>>.from(savedPlaces);
    }
    if (path.startsWith('marketplace/map/nearby/')) {
      final uri = Uri.parse('https://example.com/$path');
      final listingType = uri.queryParameters['listing_type'];
      final allListings = [
        {
          'id': 10,
          'title': 'Jaket Denim Vintage',
          'slug': 'jaket-denim',
          'description': 'Kondisi sangat baik',
          'listing_type': 'thrift',
          'listing_type_label': 'Thrift',
          'price': '150000',
          'image_url': '',
          'latitude': -6.19,
          'longitude': 106.83,
          'distance_km': 0.8,
          'store': {'id': 1, 'name': 'Thrift Lokal Menteng', 'slug': 'menteng'},
        },
        {
          'id': 11,
          'title': 'Kemeja Flanel Barter',
          'slug': 'kemeja-flanel',
          'description': 'Bisa tukar jaket',
          'listing_type': 'barter',
          'listing_type_label': 'Barter',
          'price': null,
          'image_url': '',
          'latitude': -6.20,
          'longitude': 106.84,
          'distance_km': 1.2,
          'store': {'id': 2, 'name': 'Barter Cikini', 'slug': 'cikini'},
        },
      ];
      final listings = listingType == null
          ? allListings
          : allListings
                .where((item) => item['listing_type'] == listingType)
                .toList();
      return {
        'center': {
          'latitude': -6.19,
          'longitude': 106.83,
          'label': uri.queryParameters['label'] ?? 'Jakarta Pusat',
          'source': 'predefined',
        },
        'radius_km': double.tryParse(uri.queryParameters['radius'] ?? '3') ?? 3,
        'query': uri.queryParameters['q'] ?? '',
        'stores': [
          {
            'id': 1,
            'name': 'Thrift Lokal Menteng',
            'slug': 'menteng',
            'description': 'Kurasi thrift pilihan',
            'address': 'Jl. Menteng Raya No. 5',
            'latitude': -6.19,
            'longitude': 106.83,
            'distance_km': 0.8,
          },
          {
            'id': 2,
            'name': 'Barter Cikini',
            'slug': 'cikini',
            'description': 'Tukar baju lokal',
            'address': 'Jl. Cikini Raya No. 12',
            'latitude': -6.20,
            'longitude': 106.84,
            'distance_km': 1.2,
          },
        ],
        'listings': listings,
      };
    }
    return <dynamic>[];
  }

  @override
  Future<dynamic> post(String path, Map<String, dynamic> data) async {
    requestedPaths.add('POST:$path');
    if (path == 'marketplace/map/saved-places/') {
      final created = {
        'id': _nextSavedId++,
        'name': data['name'],
        'address_label': data['address_label'],
        'notes': data['notes'] ?? '',
        'latitude': double.parse(data['latitude'].toString()),
        'longitude': double.parse(data['longitude'].toString()),
      };
      savedPlaces.add(created);
      return created;
    }
    return <String, dynamic>{};
  }

  @override
  Future<dynamic> put(String path, Map<String, dynamic> data) async {
    requestedPaths.add('PUT:$path');
    final id = int.parse(path.split('/').where((s) => s.isNotEmpty).last);
    final index = savedPlaces.indexWhere((e) => e['id'] == id);
    final updated = {
      'id': id,
      'name': data['name'],
      'address_label': data['address_label'],
      'notes': data['notes'] ?? '',
      'latitude': double.parse(data['latitude'].toString()),
      'longitude': double.parse(data['longitude'].toString()),
    };
    if (index >= 0) savedPlaces[index] = updated;
    return updated;
  }

  @override
  Future<dynamic> delete(String path) async {
    requestedPaths.add('DELETE:$path');
    final id = int.parse(path.split('/').where((s) => s.isNotEmpty).last);
    savedPlaces.removeWhere((e) => e['id'] == id);
    return null;
  }
}

void main() {
  testWidgets('renders discovery map stores, listings, and quick filters', (
    tester,
  ) async {
    final api = MockDiscoveryApiClient();
    addTearDown(api.dispose);

    await tester.pumpWidget(
      MaterialApp(home: DiscoveryPage(api: api, showMapTiles: false)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Jelajahi Peta'), findsOneWidget);
    expect(find.text('2 toko di sekitarmu'), findsOneWidget);
    expect(find.text('Thrift Lokal Menteng'), findsWidgets);
    expect(find.text('Barter Cikini'), findsWidgets);
    expect(find.text('Jaket Denim Vintage'), findsOneWidget);
    expect(find.text('Kemeja Flanel Barter'), findsOneWidget);

    await tester.tap(find.text('Barter').first);
    await tester.pumpAndSettle();

    expect(
      api.requestedPaths.any((p) => p.contains('listing_type=barter')),
      isTrue,
    );
    expect(find.text('Kemeja Flanel Barter'), findsOneWidget);
    expect(find.text('Jaket Denim Vintage'), findsNothing);
  });

  testWidgets(
    'applies radius filter from filter sheet and opens store detail',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final api = MockDiscoveryApiClient();
      addTearDown(api.dispose);

      await tester.pumpWidget(
        MaterialApp(home: DiscoveryPage(api: api, showMapTiles: false)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('discovery-filter-button')));
      await tester.pumpAndSettle();

      expect(find.text('Filter pencarian'), findsOneWidget);
      await tester.tap(find.text('5 km'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tampilkan 2 hasil'));
      await tester.pumpAndSettle();

      expect(api.requestedPaths.any((p) => p.contains('radius=5.0')), isTrue);

      await tester.tap(find.text('Lihat'));
      await tester.pumpAndSettle();
      expect(find.text('Jl. Menteng Raya No. 5'), findsOneWidget);
    },
  );

  testWidgets('creates and deletes saved place when authenticated', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final api = MockDiscoveryApiClient(authenticated: true);
    addTearDown(api.dispose);

    await tester.pumpWidget(
      MaterialApp(home: DiscoveryPage(api: api, showMapTiles: false)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Simpan tempat'), findsWidgets);
    await tester.enterText(find.byType(TextFormField).first, 'Kampus UI');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan tempat'));
    await tester.pumpAndSettle();

    expect(api.savedPlaces.length, 1);
    expect(find.text('Kampus UI'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus Kampus UI'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(api.savedPlaces, isEmpty);
  });

  Future<MockDiscoveryApiClient> pumpPage(
    WidgetTester tester, {
    bool authenticated = false,
    void Function(MockDiscoveryApiClient api)? setUp,
  }) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final api = MockDiscoveryApiClient(authenticated: authenticated);
    addTearDown(api.dispose);
    setUp?.call(api);
    await tester.pumpWidget(
      MaterialApp(home: DiscoveryPage(api: api, showMapTiles: false)),
    );
    await tester.pumpAndSettle();
    return api;
  }

  testWidgets('shows an error and recovers when retried', (tester) async {
    final api = await pumpPage(tester, setUp: (a) => a.failLocations = true);
    expect(find.textContaining('tidak dapat dimuat'), findsOneWidget);

    api.failLocations = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('2 toko di sekitarmu'), findsOneWidget);
  });

  testWidgets('picks a predefined region from the location sheet', (
    tester,
  ) async {
    final api = await pumpPage(tester);
    api.requestedPaths.clear();

    await tester.tap(find.byKey(const Key('discovery-location-picker')));
    await tester.pumpAndSettle();
    expect(find.text('Pilih lokasi pencarian'), findsOneWidget);

    await tester.tap(find.text('Depok').last);
    await tester.pumpAndSettle();

    expect(
      api.requestedPaths.where((p) => p.startsWith('marketplace/map/nearby/')),
      isNotEmpty,
    );
    expect(api.requestedPaths.any((p) => p.contains('depok')), isTrue);
  });

  testWidgets('searches an address in the location sheet and picks a result', (
    tester,
  ) async {
    final api = await pumpPage(tester);
    api.requestedPaths.clear();

    await tester.tap(find.byKey(const Key('discovery-location-picker')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'cikini');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(
      api.requestedPaths.any((p) => p.startsWith('marketplace/map/geocode/')),
      isTrue,
    );
    expect(find.text('Jl. Cikini Raya, Menteng'), findsOneWidget);

    await tester.tap(find.text('Jl. Cikini Raya, Menteng'));
    await tester.pumpAndSettle();

    expect(
      api.requestedPaths.any(
        (p) => p.startsWith('marketplace/map/nearby/') && p.contains('Cikini'),
      ),
      isTrue,
    );
  });

  testWidgets('uses the approximate location fallback', (tester) async {
    final api = await pumpPage(tester);
    api.requestedPaths.clear();

    await tester.tap(find.byKey(const Key('discovery-location-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gunakan perkiraan lokasi saya'));
    await tester.pumpAndSettle();

    expect(
      api.requestedPaths.where((p) => p.startsWith('marketplace/map/nearby/')),
      hasLength(1),
    );
  });

  testWidgets('filters by search keyword from the filter sheet', (
    tester,
  ) async {
    final api = await pumpPage(tester);
    api.requestedPaths.clear();

    await tester.tap(find.byKey(const Key('discovery-filter-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Contoh: jaket, denim, menteng'),
      'jaket',
    );
    await tester.tap(find.textContaining('Tampilkan'));
    await tester.pumpAndSettle();

    expect(api.requestedPaths.any((p) => p.contains('q=jaket')), isTrue);

    // Reset mengosongkan kata kunci dan mengembalikan radius default.
    await tester.tap(find.byKey(const Key('discovery-filter-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Tampilkan'));
    await tester.pumpAndSettle();
    expect(api.requestedPaths.last.contains('q=jaket'), isFalse);
  });

  testWidgets('edits and focuses an existing saved place', (tester) async {
    final api = await pumpPage(
      tester,
      authenticated: true,
      setUp: (a) => a.savedPlaces.add({
        'id': 7,
        'name': 'Rumah',
        'address_label': 'Jl. Margonda',
        'notes': '',
        'latitude': -6.4,
        'longitude': 106.82,
      }),
    );
    expect(find.text('Rumah'), findsOneWidget);

    api.requestedPaths.clear();
    await tester.tap(find.text('Rumah'));
    await tester.pumpAndSettle();
    expect(
      api.requestedPaths.where((p) => p.startsWith('marketplace/map/nearby/')),
      isNotEmpty,
    );

    await tester.tap(find.byTooltip('Edit Rumah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Rumah Baru');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan perubahan'));
    await tester.pumpAndSettle();

    expect(api.requestedPaths, contains('PUT:marketplace/map/saved-places/7/'));
    expect(api.savedPlaces.single['name'], 'Rumah Baru');
  });

  testWidgets('saved places disappear after logging out', (tester) async {
    final api = await pumpPage(
      tester,
      authenticated: true,
      setUp: (a) => a.savedPlaces.add({
        'id': 7,
        'name': 'Rumah',
        'address_label': 'Jl. Margonda',
        'notes': '',
        'latitude': -6.4,
        'longitude': 106.82,
      }),
    );
    expect(find.text('Rumah'), findsOneWidget);

    api.authenticated = false;
    api.notifyListeners();
    await tester.pumpAndSettle();

    expect(find.text('Rumah'), findsNothing);
  });
}

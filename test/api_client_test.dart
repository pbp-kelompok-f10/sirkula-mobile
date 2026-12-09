import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sirkula_mobile/core/api_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('uses the PWS backend unless API_BASE_URL overrides it', () {
    final client = ApiClient();
    addTearDown(client.dispose);
    expect(
      client.baseUrl,
      const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'https://zayyan-ramadzaki-sirkula.pws.cs.ui.ac.id',
      ),
    );
  });

  test(
    'login sends credentials and uses the token for profile requests',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final paths = <String>[];
      final client = ApiClient(
        baseUrl: 'https://api.example.test/',
        client: MockClient((request) async {
          expect(request.url.scheme, 'https');
          expect(request.url.host, 'api.example.test');
          paths.add(request.url.path);
          if (request.url.path.endsWith('/accounts/login/')) {
            expect(jsonDecode(request.body), {
              'email': 'user@example.com',
              'password': 'secret',
            });
            return http.Response('{"token":"example-token"}', 200);
          }
          expect(request.headers['Authorization'], 'Token example-token');
          return http.Response('{"display_name":"Pengguna"}', 200);
        }),
      );
      addTearDown(client.dispose);

      await client.login('user@example.com', 'secret');
      expect(client.isAuthenticated, isTrue);
      final profile = await client.get('accounts/profile/') as Map;
      expect(profile['display_name'], 'Pengguna');
      expect(paths, ['/api/v1/accounts/login/', '/api/v1/accounts/profile/']);
    },
  );

  test(
    'loginWithGoogle posts token to oauth endpoint and stores session token',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final paths = <String>[];
      final client = ApiClient(
        baseUrl: 'https://api.example.test',
        client: MockClient((request) async {
          paths.add(request.url.path);
          if (request.url.path.endsWith('/accounts/oauth/google/')) {
            expect(jsonDecode(request.body), {'id_token': 'google-id-token'});
            return http.Response('{"token":"oauth-token","created":true}', 201);
          }
          expect(request.headers['Authorization'], 'Token oauth-token');
          return http.Response('{"display_name":"Budi"}', 200);
        }),
      );
      addTearDown(client.dispose);

      final created = await client.loginWithGoogle(idToken: 'google-id-token');
      expect(created, isTrue);
      expect(client.isAuthenticated, isTrue);
      final profile = await client.get('accounts/profile/') as Map;
      expect(profile['display_name'], 'Budi');
      expect(paths, [
        '/api/v1/accounts/oauth/google/',
        '/api/v1/accounts/profile/',
      ]);
    },
  );
  for (final failure in <String>['401', 'offline']) {
    test('logout clears the local session even when the server fails '
        '($failure)', () async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_token': 'stale-token',
        'session_id': 'old-session',
      });
      const storage = FlutterSecureStorage();
      final client = ApiClient(
        baseUrl: 'https://api.example.test',
        client: MockClient((request) async {
          if (failure == 'offline') {
            throw http.ClientException('Tidak ada koneksi');
          }
          return http.Response('{"detail":"Token tidak valid."}', 401);
        }),
      );
      addTearDown(client.dispose);
      await client.restoreSession();
      expect(client.isAuthenticated, isTrue);

      await client.logout();

      expect(client.isAuthenticated, isFalse);
      expect(await storage.read(key: 'auth_token'), isNull);
      expect(await storage.read(key: 'session_id'), isNull);
    });
  }

  test('login without remember keeps the token only in memory', () async {
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'old-token'});
    const storage = FlutterSecureStorage();
    final client = ApiClient(
      baseUrl: 'https://api.example.test',
      client: MockClient(
        (request) async => http.Response('{"token":"fresh-token"}', 200),
      ),
    );
    addTearDown(client.dispose);

    await client.login('user@example.com', 'secret', remember: false);

    expect(client.isAuthenticated, isTrue);
    expect(await storage.read(key: 'auth_token'), isNull);
  });

  test('currentUsername reads the profile once per session', () async {
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'token'});
    var calls = 0;
    final client = ApiClient(
      baseUrl: 'https://api.example.test',
      client: MockClient((request) async {
        calls++;
        expect(request.url.path, '/api/v1/accounts/profile/');
        return http.Response('{"username":"penjual"}', 200);
      }),
    );
    addTearDown(client.dispose);
    expect(await client.currentUsername(), isNull);
    await client.restoreSession();
    expect(await client.currentUsername(), 'penjual');
    expect(await client.currentUsername(), 'penjual');
    expect(calls, 1);
  });

  test(
    'requests private photos only from the API with token and blocks redirects',
    () async {
      FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
      final requests = <http.Request>[];
      final client = ApiClient(
        client: MockClient((request) async {
          requests.add(request);
          if (request.url.path.endsWith('/8/')) {
            return http.Response(
              '',
              302,
              headers: {'location': 'https://example.test/photo'},
            );
          }
          expect(request.headers['Accept'], '*/*');
          return http.Response.bytes(
            [1, 2, 3],
            200,
            headers: {'content-type': 'image/png'},
          );
        }),
      );
      addTearDown(client.dispose);

      await expectLater(
        client.getWardrobePhoto(7),
        throwsA(isA<ApiException>()),
      );
      expect(requests, isEmpty);
      await client.restoreSession();
      expect(await client.getWardrobePhoto(7), [1, 2, 3]);
      final request = requests.single;
      expect(request.url.origin, client.baseUrl);
      expect(request.url.path, '/api/v1/wardrobe/photos/7/');
      expect(request.headers['Authorization'], 'Token test-token');
      expect(request.followRedirects, isFalse);
      await expectLater(
        client.getWardrobePhoto(8),
        throwsA(isA<ApiException>()),
      );
      expect(requests, hasLength(2));
    },
  );

  test('uploads an active item with repeated photo fields and token', () async {
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
    final client = ApiClient(
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/wardrobe/items/');
        expect(request.method, 'POST');
        expect(request.followRedirects, isFalse);
        expect(request.headers['Authorization'], 'Token test-token');
        expect(
          request.headers['content-type'],
          startsWith('multipart/form-data; boundary='),
        );
        expect(request.body, contains('name="category"\r\n\r\n7'));
        expect(request.body, contains('name="name"\r\n\r\nKemeja'));
        expect(request.body, contains('name="status"\r\n\r\nactive'));
        expect(request.body, contains('name="photos"; filename="front.jpg"'));
        expect(request.body, contains('name="photos"; filename="back.jpg"'));
        return http.Response('{"id":42}', 201);
      }),
    );
    addTearDown(client.dispose);

    Future<Map<String, dynamic>> upload() => client.createWardrobeItem(
      name: ' Kemeja ',
      categoryId: 7,
      photos: [
        (filename: 'front.jpg', bytes: Uint8List.fromList([1, 2])),
        (filename: 'back.jpg', bytes: Uint8List.fromList([3, 4])),
      ],
    );

    await expectLater(
      upload(),
      throwsA(
        isA<ApiException>().having((error) => error.statusCode, 'status', 401),
      ),
    );
    await client.restoreSession();
    expect((await upload())['id'], 42);
  });

  test(
    'patch sends photo replacements and delete accepts an empty 204',
    () async {
      FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
      final methods = <String>[];
      final client = ApiClient(
        client: MockClient((request) async {
          methods.add(request.method);
          expect(request.url.path, '/api/v1/wardrobe/items/42/');
          expect(request.headers['Authorization'], 'Token test-token');
          expect(request.followRedirects, isFalse);
          if (request.method == 'PATCH') {
            expect(request.body, contains('name="delete_photos[0]"\r\n\r\n11'));
            expect(request.body, contains('name="photos"; filename="new.png"'));
            return http.Response('{"id":42}', 200);
          }
          expect(request.method, 'DELETE');
          expect(request.body, isEmpty);
          return http.Response('', 204);
        }),
      );
      addTearDown(client.dispose);
      await client.restoreSession();
      final item = await client.updateWardrobeItem(
        itemId: 42,
        name: 'Kemeja',
        categoryId: 3,
        newPhotos: [
          (filename: 'new.png', bytes: Uint8List.fromList([1, 2])),
        ],
        deletePhotoIds: [11],
      );
      expect(item['id'], 42);
      await client.deleteWardrobeItem(42);
      expect(methods, ['PATCH', 'DELETE']);
    },
  );

  test(
    'reads a versioned private outfit preview from the configured backend',
    () async {
      FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
      const id = '36c307d0-40f9-4b8c-b690-cfb6c4d454ff';
      final paths = <String>[];
      final client = ApiClient(
        client: MockClient((request) async {
          paths.add(request.url.path);
          expect(request.method, 'GET');
          expect(request.headers['Authorization'], 'Token test-token');
          expect(request.url.queryParameters, {'version': '3'});
          if (request.url.path.endsWith('/image/')) {
            expect(request.headers['Accept'], '*/*');
            expect(request.followRedirects, isFalse);
            return http.Response.bytes(
              [1, 2, 3],
              200,
              headers: {'content-type': 'image/png'},
            );
          }
          return http.Response(
            '{"preview_status":"ready","preview_url":"https://example.test/image"}',
            200,
          );
        }),
      );
      addTearDown(client.dispose);

      await expectLater(
        client.getOutfitPreviewImage(id, 3),
        throwsA(isA<ApiException>()),
      );
      expect(paths, isEmpty);
      await client.restoreSession();
      expect(await client.getOutfitPreviewStatus(id, 3), 'ready');
      expect(await client.getOutfitPreviewImage(id, 3), [1, 2, 3]);
      expect(paths, [
        '/api/v1/outfits/conversations/$id/preview/',
        '/api/v1/outfits/conversations/$id/preview/image/',
      ]);
    },
  );

  test(
    'uses only match-only routes and sends the preview POST with its version',
    () async {
      FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
      const id = '84450fa9-06ee-4818-be3d-e35eddd1094b';
      final paths = <String>[];
      final api = ApiClient(
        client: MockClient((request) async {
          paths.add(request.url.path);
          expect(request.method, 'POST');
          expect(request.followRedirects, isFalse);
          expect(request.headers['Authorization'], 'Token test-token');
          final body = jsonDecode(request.body) as Map;
          if (request.url.path.endsWith('/preview/')) {
            expect(request.url.queryParameters, {'version': '2'});
            expect(body, isEmpty);
            return http.Response('{"preview_status":"queued"}', 200);
          }
          expect(body['request_key'], id);
          if (request.url.path.endsWith('/match/')) {
            expect(body['version'], 1);
          } else {
            expect(body['recommendation'], 'best');
          }
          return http.Response('{}', 200);
        }),
      );
      addTearDown(api.dispose);
      await api.restoreSession();
      await api.matchOutfit(
        prompt: 'best',
        requestKey: id,
        recommendation: 'best',
      );
      await api.matchOutfit(
        prompt: 'acak',
        requestKey: id,
        conversationId: id,
        version: 1,
      );
      expect(await api.generateOutfitPreview(id, 2), 'queued');
      expect(paths, [
        '/api/v1/outfits/matches/',
        '/api/v1/outfits/conversations/$id/match/',
        '/api/v1/outfits/conversations/$id/preview/',
      ]);
    },
  );

  test('selected matching sends the wardrobe item instead of a mode', () async {
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
    Map? sent;
    final api = ApiClient(
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/outfits/matches/');
        sent = jsonDecode(request.body) as Map;
        return http.Response('{}', 200);
      }),
    );
    addTearDown(api.dispose);
    await api.restoreSession();
    await api.matchOutfit(
      prompt: 'Pasangan untuk Kemeja',
      requestKey: '84450fa9-06ee-4818-be3d-e35eddd1094b',
      itemId: 12,
    );
    expect(sent?['item'], 12);
    expect(sent?.containsKey('recommendation'), isFalse);
  });

  test('supports PUT, PATCH, DELETE, and multipart requests', () async {
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'tok-123'});
    final methods = <String>[];
    final client = ApiClient(
      client: MockClient((request) async {
        methods.add(request.method);
        expect(request.headers['Authorization'], 'Token tok-123');
        if (request.method == 'DELETE') {
          return http.Response('', 204);
        }
        return http.Response('{"ok":true}', 200);
      }),
    );
    addTearDown(client.dispose);

    await client.restoreSession();
    expect(await client.put('marketplace/map/saved-places/1/', {'name': 'A'}), {
      'ok': true,
    });
    expect(await client.patch('marketplace/my/products/1/', {'name': 'B'}), {
      'ok': true,
    });
    expect(await client.delete('marketplace/my/products/1/'), isNull);
    expect(
      await client.sendMultipart(
        'POST',
        'marketplace/my/products/',
        fields: {'name': 'Jaket'},
      ),
      {'ok': true},
    );
    expect(methods, ['PUT', 'PATCH', 'DELETE', 'POST']);
  });

  group('error responses', () {
    Future<ApiException> failWith(int status, Object? body) async {
      FlutterSecureStorage.setMockInitialValues({});
      final client = ApiClient(
        client: MockClient(
          (_) async => http.Response(
            body == null ? '' : jsonEncode(body),
            status,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );
      addTearDown(client.dispose);
      try {
        await client.post('bartering/offers/1/accept/', {});
      } on ApiException catch (error) {
        return error;
      }
      fail('Permintaan seharusnya gagal.');
    }

    test('401 asks the user to log in again', () async {
      final error = await failWith(401, {'detail': 'Invalid token.'});
      expect(
        error.message,
        'Kamu tidak memiliki akses. Silakan login kembali.',
      );
      expect(error.statusCode, 401);
    });

    test('403 keeps the backend message and code', () async {
      final error = await failWith(403, {
        'detail': 'Generate preview dinonaktifkan.',
        'code': 'preview_disabled',
      });
      expect(error.message, 'Generate preview dinonaktifkan.');
      expect(error.code, 'preview_disabled');
    });

    test('403 with the default DRF message is translated', () async {
      final error = await failWith(403, {
        'detail': 'You do not have permission to perform this action.',
      });
      expect(error.message, 'Kamu tidak memiliki akses untuk tindakan ini.');
      expect(error.code, isNull);
    });

    test('other errors expose the backend code', () async {
      final error = await failWith(409, {
        'detail': 'Pakaian sedang disinkronkan.',
        'code': 'busy',
      });
      expect(error.message, 'Pakaian sedang disinkronkan.');
      expect(error.code, 'busy');
      expect(error.statusCode, 409);
    });
  });

  test('remembers a session sent in the X-Session-Id header', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final cookies = <String?>[];
    final client = ApiClient(
      client: MockClient((request) async {
        cookies.add(request.headers['Cookie']);
        return http.Response('{}', 200, headers: {'x-session-id': 'xyz789'});
      }),
    );
    addTearDown(client.dispose);

    await client.get('transactions/cart/');
    await client.get('transactions/cart/');

    expect(cookies, [null, 'sessionid=xyz789']);
  });
}

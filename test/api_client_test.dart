import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sirkula_mobile/core/api_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'login sends credentials and uses the token for profile requests',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final paths = <String>[];
      final client = ApiClient(
        client: MockClient((request) async {
          expect(request.url.scheme, 'https');
          expect(request.url.host, 'zayyan-ramadzaki-sirkula.pws.cs.ui.ac.id');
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
}
